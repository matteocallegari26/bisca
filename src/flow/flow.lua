-- Controller di un giro: guida run e mano, fa giocare i bot, accetta l'input
-- umano solo quando è il suo turno e nessuna animazione è in corso, ed emette
-- eventi verso la scena tramite opts.onEvent(ev, done).

local Seq = require("src.flow.seq")
local Bot = require("src.core.bot")
local Config = require("src.core.config")

local Flow = {}
Flow.__index = Flow

local function defaultDelay()
  local a, b = Config.botDelay[1], Config.botDelay[2]
  return a + love.math.random() * (b - a)
end

function Flow.new(run, opts)
  opts = opts or {}
  local f = setmetatable({}, Flow)
  f.run = run
  f.onEvent = opts.onEvent or function(_, done) done() end
  f.botDelay = opts.botDelay or defaultDelay
  f.autoHuman = opts.autoHuman or false
  f.seq = Seq.new()
  f.mano = nil
  f.manoClosed = false
  f.finished = nil
  f.timer = nil
  f.thinking = false
  f.lastResult = nil
  f.lastBreakdown = nil
  return f
end

function Flow:emit(events)
  for _, ev in ipairs(events or {}) do
    self.seq:add(function(done) self.onEvent(ev, done) end)
  end
end

function Flow:start()
  local info = self.run:startGiro()
  self:emit({{type = "giroStart", giro = info.giro, boss = info.boss}})
  self:beginMano()
  self.seq:update(0)  -- il primo evento parte subito
end

function Flow:beginMano()
  self.mano = self.run:newMano()
  self.manoClosed = false
  self.timer = nil
  self:emit(self.mano:deal())
end

function Flow:isHumanTurn()
  return self.mano and self.mano.turn == 1 and not self.autoHuman
end

function Flow:waitingHuman()
  if self.finished or not self.mano or self.seq:busy() then return nil end
  if not self:isHumanTurn() then return nil end
  local ph = self.mano.phase
  if ph == "predict" or ph == "play" then return ph end
  return nil
end

-- Tempo rimasto con La Fretta. Il timer si arma la prima volta che si aspetta
-- l'umano (qui o in update) e scende solo negli update successivi.
function Flow:timeLeft()
  if not self:waitingHuman() then return nil end
  local limit = self.run:rules().timer
  if limit and not self.timer then self.timer = limit end
  return self.timer
end

function Flow:actFor(p)
  local mano = self.mano
  if not mano or mano.turn ~= p then return end
  local level = self.run:botLevel()
  local view = mano:viewFor(p)
  if mano.phase == "predict" then
    local n = Bot.predict(view, level, self.run.rng, mano:legalPredictions(p))
    self:emit(mano:predict(p, n))
  elseif mano.phase == "play" then
    self:emit(mano:play(p, Bot.move(view, level, self.run.rng, mano.hands[p])))
  end
end

function Flow:randomHumanMove()
  local mano = self.mano
  local rng = self.run.rng
  if mano.phase == "predict" then
    local legal = mano:legalPredictions(1)
    self:predict(legal[rng:random(1, #legal)])
  else
    local hand = mano.hands[1]
    self:play(hand[rng:random(1, #hand)].id, rng:random(0, 1) == 1)
  end
end

function Flow:closeMano()
  self.manoClosed = true
  local run = self.run
  local result = run:finishMano(self.mano)
  self.lastResult = result
  local events = {}
  for _, r in ipairs(result.bots) do
    if r.lost > 0 then events[1] = {type = "botLives", rows = result.bots} end
  end
  if result.hit then
    events[#events + 1] = {type = "score", result = result.score, info = result}
  else
    events[#events + 1] = {type = "miss", livesLost = result.livesLost, coinsLost = result.coinsLost,
                           cancelled = result.cancelled, info = result}
  end
  for _, rw in ipairs(result.rewards) do
    events[#events + 1] = {type = "reward", jokerIndex = rw.jokerIndex, reward = rw.reward}
  end
  if events[1].type == "botLives" then events[#events + 1] = {type = "botLivesEnd"} end
  if result.matto then events[#events + 1] = {type = "matto", players = result.matto} end
  if result.tableWon and not run.gameOver then events[#events + 1] = {type = "tableWon"} end
  self:emit(events)
  if run.gameOver then
    self:emit({{type = "gameOver"}})
    self.seq:add(function(done) self.finished = "gameOver"; done() end)
  elseif run:nextStep() == "mano" then
    self.seq:add(function(done) self:beginMano(); done() end)
  else
    local b = run:endGiro()
    self.lastBreakdown = b
    self:emit({{type = "giroEnd", breakdown = b}})
    self.seq:add(function(done) self.finished = "giroEnd"; done() end)
  end
end

function Flow:update(dt)
  self.seq:update(dt)
  if self.finished or self.seq:busy() or not self.mano then return end
  local mano = self.mano
  if mano.phase == "done" then
    if not self.manoClosed then self:closeMano() end
    return
  end
  if self:isHumanTurn() then
    local rules = self.run:rules()
    if rules.timer then
      if not self.timer then
        self.timer = rules.timer
      else
        self.timer = self.timer - dt
        if self.timer <= 0 then self:randomHumanMove() end
      end
    end
    return
  end
  if not self.thinking then
    self.thinking = true
    local p = mano.turn
    self.seq:wait(self.botDelay())
    self.seq:add(function(done)
      self.thinking = false
      self:actFor(p)
      done()
    end)
  end
end

function Flow:predict(n)
  if self:waitingHuman() ~= "predict" then return false end
  local ev = self.mano:predict(1, n)
  if not ev then return false end
  self.timer = nil
  self:emit(ev)
  return true
end

-- high: per l'Asso di Denari, più alta (vero) o più bassa (falso).
function Flow:play(cardId, high)
  if self:waitingHuman() ~= "play" then return false end
  local ev = self.mano:play(1, cardId, high)
  if not ev then return false end
  self.timer = nil
  self:emit(ev)
  return true
end

function Flow:useBaro(target)
  if not self.mano or self.mano.phase == "done" then return nil end
  return self.run:useBaro(self.mano, target)
end

function Flow:useRipensamento(delta)
  if not self.mano then return false end
  return self.run:useRipensamento(self.mano, delta)
end

return Flow

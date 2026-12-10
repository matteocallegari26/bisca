-- Partita di Bisca classica tra più persone: solo regole, niente rete.
-- I giocatori sono identificati dal loro id; il motore della mano (core/mano)
-- lavora per posti 1..n tra i giocatori ancora in gioco.
--
-- Ogni azione restituisce la lista degli eventi, oppure nil se non è valida.
-- Gli eventi contengono tutto: prima di spedirli si passano da viewEvent, che
-- toglie le carte che il destinatario non può vedere.
local Config = require("src.core.config")
local Cards = require("src.core.cards")
local Mano = require("src.core.mano")
local Bot = require("src.core.bot")

local Match = {}
Match.__index = Match

Match.LIMIT = {predict = 25, play = 20}   -- secondi per decidere
Match.GRACE = 3                           -- margine per rete e animazioni
Match.PAUSE = 4.5                         -- riepilogo tra una mano e l'altra

-- Quanto durano sul tavolo le animazioni prima che si possa giocare.
local ANIM = {deal = 0.12, dealEnd = 1.0, move = 0.6, trick = 1.4}

local function copy(t) local o = {}; for k, v in pairs(t) do o[k] = v end; return o end

function Match.new(opts)
  local m = setmetatable({}, Match)
  m.players = copy(opts.players)      -- tutti, nell'ordine dei posti
  m.rng = opts.rng
  m.alive = copy(opts.players)
  m.lives, m.gone, m.fallen = {}, {}, {}
  for _, id in ipairs(m.players) do m.lives[id] = opts.lives or Config.startLives end
  m.giro, m.index = 1, 0
  m.matto = {}                        -- chi ha avuto la vita del matto
  m.state = "new"                     -- play | pause | over
  m.level = Bot.level("esperto")
  return m
end

-- Posto (1..n) di un giocatore tra quelli in gioco.
function Match:seat(id)
  for i, a in ipairs(self.seats or {}) do if a == id then return i end end
end

function Match:start()
  self.dealer = self.players[self.rng:random(1, #self.players)]
  return self:beginMano()
end

-- Il prossimo in gioco dopo id, nell'ordine dei posti.
local function nextAlive(self, id)
  local n, at = #self.players, 1
  for i, p in ipairs(self.players) do if p == id then at = i end end
  for k = 1, n do
    local p = self.players[(at + k - 1) % n + 1]
    if self.lives[p] > 0 then return p end
  end
end

function Match:beginMano()
  self.index = self.index + 1
  if self.index > #Config.handSizes then self.index, self.giro = 1, self.giro + 1 end
  if self.giro > 1 or self.index > 1 then self.dealer = nextAlive(self, self.dealer) end
  self.seats = copy(self.alive)
  self.mano = Mano.new{nPlayers = #self.seats, dealer = self:seat(self.dealer),
    handSize = Config.handSizes[self.index], rng = self.rng, rules = {}}
  self.mano:deal()
  self.state = "play"
  local hands = {}
  for i, id in ipairs(self.seats) do
    hands[id] = {}
    for k, c in ipairs(self.mano.hands[i]) do hands[id][k] = c.id end
  end
  local evs = {{type = "mano", giro = self.giro, index = self.index, handSize = self.mano.handSize,
    dealer = self.dealer, players = copy(self.seats), lives = copy(self.lives), hands = hands, matto = copy(self.matto)}}
  self:pushTurn(evs, ANIM.deal * #self.seats * self.mano.handSize + ANIM.dealEnd)
  return evs
end

-- Annuncia il turno e fa partire il tempo, dopo le animazioni in corso.
function Match:pushTurn(evs, anim)
  self.turn = self.seats[self.mano.turn]
  local phase = self.mano.phase
  -- nella mano da una carta chi ha l'Asso di Denari lo scopre al suo turno: deve scegliere
  local choice = phase == "play" and self.mano.handSize == 1 and Cards.isChoice(self.mano.hands[self.mano.turn][1]) or nil
  evs[#evs + 1] = {type = "turn", player = self.turn, phase = phase, limit = Match.LIMIT[phase], choice = choice}
  self.timer = self.gone[self.turn] and anim + 0.8 or anim + Match.LIMIT[phase] + Match.GRACE
end

-- Traduce gli eventi del motore da posti a id.
function Match:translate(list, auto)
  local evs, anim = {}, ANIM.move
  for _, e in ipairs(list) do
    if e.type == "predict" then
      evs[#evs + 1] = {type = "predict", player = self.seats[e.player], value = e.value, auto = auto}
    elseif e.type == "play" then
      evs[#evs + 1] = {type = "play", player = self.seats[e.player], card = e.card.id, high = e.high, auto = auto}
    elseif e.type == "trick" then
      evs[#evs + 1] = {type = "trick", winner = self.seats[e.winner], card = e.winningCard.id}
      anim = ANIM.trick
    elseif e.type == "manoEnd" then
      self:endMano(evs, e.summary)
      return evs
    end
  end
  self:pushTurn(evs, anim)
  return evs
end

function Match:endMano(evs, summary)
  self.turn = nil
  local rows, down = {}, {}
  for i, id in ipairs(self.seats) do
    local s = summary[i]
    local lost = math.min(self.lives[id], math.abs(s.pred - s.tricks))
    self.lives[id] = self.lives[id] - lost
    if self.gone[id] then self.lives[id] = 0 end
    rows[i] = {id = id, pred = s.pred, tricks = s.tricks, lost = lost}
    if self.lives[id] <= 0 then down[#down + 1] = id end
  end
  -- vita del matto: il primo che arriva a 0 torna con una vita. Vale una volta
  -- per partita; se i primi cadono nella stessa mano tornano tutti.
  local matto
  if #self.matto == 0 then
    for _, id in ipairs(down) do if not self.gone[id] then self.matto[#self.matto + 1] = id; self.lives[id] = 1 end end
    if #self.matto > 0 then
      matto = copy(self.matto)
      local still = {}
      for _, id in ipairs(down) do if self.lives[id] <= 0 then still[#still + 1] = id end end
      down = still
    end
  end
  -- cadono tutti insieme: spareggio con una vita tra chi è ancora al tavolo
  local tie = false
  if #down == #self.seats then
    local back = {}
    for _, id in ipairs(down) do if not self.gone[id] then back[#back + 1] = id end end
    if #back > 0 then
      tie = #back > 1
      for _, id in ipairs(back) do self.lives[id] = 1 end
    end
  end
  local alive, out = {}, {}
  for _, id in ipairs(self.seats) do
    if self.lives[id] > 0 then alive[#alive + 1] = id else out[#out + 1] = id; self.fallen[#self.fallen + 1] = id end
  end
  self.alive = alive
  for _, r in ipairs(rows) do r.lives = self.lives[r.id] end
  evs[#evs + 1] = {type = "manoEnd", summary = rows, out = out, tie = tie, matto = matto}
  self.state, self.timer = "pause", ANIM.trick + Match.PAUSE
  self:checkEnd(evs)
end

-- Chiude la partita se resta al massimo un giocatore presente.
function Match:checkEnd(evs)
  local here = {}
  for _, id in ipairs(self.alive) do if not self.gone[id] then here[#here + 1] = id end end
  if #here > 1 then return end
  local winner = here[1] or self.alive[1] or self.fallen[#self.fallen]
  local ranking = {winner}
  for _, id in ipairs(self.alive) do if id ~= winner then ranking[#ranking + 1] = id end end
  for i = #self.fallen, 1, -1 do if self.fallen[i] ~= winner then ranking[#ranking + 1] = self.fallen[i] end end
  self.alive = {winner}
  self.state, self.turn, self.timer = "over", nil, nil
  evs[#evs + 1] = {type = "matchEnd", winner = winner, ranking = ranking}
end

---------------------------------------------------------------- azioni

function Match:predict(id, n, auto)
  if self.state ~= "play" or id ~= self.turn or type(n) ~= "number" then return nil end
  local list = self.mano:predict(self:seat(id), n)
  return list and self:translate(list, auto)
end

-- Nella mano da una carta la propria carta non si conosce: si gioca quella.
function Match:play(id, card, high, auto)
  if self.state ~= "play" or id ~= self.turn or self.mano.phase ~= "play" then return nil end
  local seat = self:seat(id)
  if self.mano.handSize == 1 then card = self.mano.hands[seat][1].id end
  if not Cards.byId[card] then return nil end
  local list = self.mano:play(seat, card, high)
  return list and self:translate(list, auto)
end

-- Mossa del banco per chi è assente o ha finito il tempo.
function Match:auto(id)
  if self.state ~= "play" or id ~= self.turn then return nil end
  local seat = self:seat(id)
  local view = self.mano:viewFor(seat)
  if self.mano.phase == "predict" then
    return self:predict(id, Bot.predict(view, self.level, self.rng, self.mano:legalPredictions(seat)), true)
  end
  local card, high = Bot.move(view, self.level, self.rng, self.mano.hands[seat])
  return self:play(id, card, high, true)
end

-- Un giocatore se ne va: il banco finisce la mano per lui.
function Match:drop(id)
  local evs = {}
  if self.state == "over" or self.gone[id] or self.lives[id] == nil then return evs end
  self.gone[id] = true
  self:checkEnd(evs)
  if self.state == "pause" then
    for i, a in ipairs(self.alive) do
      if a == id then table.remove(self.alive, i); self.lives[id] = 0; self.fallen[#self.fallen + 1] = id; break end
    end
  elseif self.state == "play" and self.turn == id then
    self.timer = math.min(self.timer, 0.8)
  end
  return evs
end

function Match:update(dt)
  if not self.timer then return {} end
  self.timer = self.timer - dt
  if self.timer > 0 then return {} end
  if self.state == "pause" then return self:beginMano() end
  return self:auto(self.turn) or {}
end

---------------------------------------------------------------- cosa vede ciascuno

-- Le mani visibili per id: la propria, o quelle altrui nella mano da una carta.
function Match:visibleHands(hands, handSize, id)
  local out = {}
  local playing = hands[id] ~= nil
  for p, h in pairs(hands) do
    local mine = p == id
    if playing and ((handSize > 1 and mine) or (handSize == 1 and not mine)) then out[p] = h end
  end
  return out
end

function Match:viewEvent(ev, id)
  if ev.type ~= "mano" then return ev end
  local v = copy(ev)
  v.hands = self:visibleHands(ev.hands, ev.handSize, id)
  return v
end

-- Stato completo per chi entra a partita in corso.
function Match:snapshot(id)
  local m = self.mano
  local hands, left, predictions, tricks, trick = {}, {}, {}, {}, {}
  for i, p in ipairs(self.seats) do
    hands[p] = {}
    for k, c in ipairs(m.hands[i]) do hands[p][k] = c.id end
    left[p], predictions[p], tricks[p] = #m.hands[i], m.predictions[i], m.tricksWon[i]
  end
  for k, pl in ipairs(m.trick and m.trick.plays or {}) do trick[k] = {player = self.seats[pl.player], card = pl.card.id, high = pl.high} end
  return {type = "snapshot", giro = self.giro, index = self.index, handSize = m.handSize, dealer = self.dealer,
    players = copy(self.seats), lives = copy(self.lives), hands = self:visibleHands(hands, m.handSize, id),
    left = left, predictions = predictions, tricks = tricks, trick = trick, phase = m.phase, turn = self.turn,
    matto = copy(self.matto)}
end

return Match

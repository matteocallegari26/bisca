-- Per il tavolo fa le veci di src/flow/flow.lua quando si gioca in rete: prende
-- gli eventi del server, tiene una copia della mano come la vede questo
-- giocatore (lui è sempre il posto 1) e li passa alla scena uno alla volta.
-- Le carte che non può vedere hanno id 0.
local Seq = require("src.flow.seq")
local Cards = require("src.core.cards")
local Mano = require("src.core.mano")

local NetFlow = {}
NetFlow.__index = NetFlow

local HIDDEN = {id = 0, suit = 1, rank = 1}
local function card(id) return Cards.byId[id] or HIDDEN end

-- opts: me (id), take() → eventi nuovi, send(msg), onEvent(ev, done).
function NetFlow.new(opts)
  return setmetatable({me = opts.me, take = opts.take, sendMsg = opts.send, onEvent = opts.onEvent,
    seq = Seq.new(), mano = nil, ids = {}, lives = {}, matto = {}, giro = 1, index = 0, watching = true, sent = false}, NetFlow)
end

function NetFlow:start() end

-- Posto (qui) di un giocatore.
function NetFlow:seatOf(id)
  for p, x in ipairs(self.ids) do if x == id then return p end end
end

---------------------------------------------------------------- copia della mano

local Mirror = {}
Mirror.__index = Mirror
Mirror.legalPredictions = Mano.legalPredictions

-- Gira i posti in modo che chi gioca qui sia il primo.
local function seats(self, players)
  local at
  for i, id in ipairs(players) do if id == self.me then at = i end end
  self.watching = at == nil
  self.ids = {}
  for k = 1, #players do self.ids[k] = players[((at or 1) + k - 2) % #players + 1] end
end

local function newMirror(self, e)
  seats(self, e.players)
  self.lives, self.giro, self.index = e.lives, e.giro, e.index
  self.matto = {}      -- id → true per chi ha avuto la vita del matto
  for _, id in ipairs(e.matto or {}) do self.matto[id] = true end
  local m = setmetatable({nPlayers = #self.ids, handSize = e.handSize, dealer = self:seatOf(e.dealer), hands = {},
    predictions = {}, tricksWon = {}, trickLog = {}, trick = {plays = {}}, phase = "deal", rules = {}}, Mirror)
  for p = 1, m.nPlayers do m.hands[p], m.tricksWon[p] = {}, 0 end
  self.mano, self.sent = m, false
  return m
end

local function removeCard(hand, id)
  for i, c in ipairs(hand) do if c.id == id then return table.remove(hand, i) end end
  return table.remove(hand)
end

---------------------------------------------------------------- eventi

-- Ogni funzione aggiorna la copia e restituisce gli eventi per la scena.
local E = {}

function E:mano(e)
  local out = {}
  if e.index == 1 then out[1] = {type = "giroStart", giro = e.giro} end
  local m = newMirror(self, e)
  for k = 1, e.handSize do
    for i = 1, m.nPlayers do
      local p = (m.dealer + i - 1) % m.nPlayers + 1
      local h = e.hands[self.ids[p]]
      local c = card(h and h[k])
      m.hands[p][k] = c
      out[#out + 1] = {type = "deal", player = p, card = c}
    end
  end
  return out
end

function E:turn(e)
  local m = self.mano
  m.turn, m.phase = self:seatOf(e.player), e.phase
  self.sent, self.left, self.limit = false, e.limit, e.limit
  -- mano da una carta: la mia è l'Asso di Denari, adesso la vedo e scelgo
  if e.choice and m.turn == 1 and not self.watching then
    m.hands[1][1] = Cards.get(4, 1)
    return {{type = "choice", card = m.hands[1][1]}}
  end
end

function E:predict(e)
  local p = self:seatOf(e.player)
  self.mano.predictions[p] = e.value
  return {{type = "predict", player = p, value = e.value, auto = e.auto}}
end

function E:play(e)
  local p, c = self:seatOf(e.player), card(e.card)
  removeCard(self.mano.hands[p], e.card)
  table.insert(self.mano.trick.plays, {player = p, card = c, high = e.high})
  return {{type = "play", player = p, card = c, high = e.high, auto = e.auto}}
end

function E:trick(e)
  local m, p = self.mano, self:seatOf(e.winner)
  m.tricksWon[p] = m.tricksWon[p] + 1
  m.trickLog[#m.trickLog + 1] = {winner = p}
  m.trick = {plays = {}}
  m.turn, self.left = nil, nil
  return {{type = "trick", winner = p, winningCard = card(e.card)}}
end

function E:manoEnd(e)
  self.mano.phase, self.mano.turn = "done", nil
  local summary, rows = {}, {}
  for _, r in ipairs(e.summary) do
    local p = self:seatOf(r.id)
    summary[p] = {pred = r.pred, tricks = r.tricks}
    rows[p] = {id = r.id, lost = r.lost, lives = r.lives}
  end
  return {{type = "manoEnd", summary = summary}, {type = "lives", rows = rows, out = e.out, tie = e.tie, matto = e.matto}}
end

function E:matchEnd(e)
  if self.mano then self.mano.turn = nil end
  return {{type = "matchEnd", winner = e.winner, ranking = e.ranking}}
end

function E:snapshot(e)
  local m = newMirror(self, e)
  for p, id in ipairs(self.ids) do
    for k = 1, e.left[id] or 0 do m.hands[p][k] = card(e.hands[id] and e.hands[id][k]) end
    m.predictions[p], m.tricksWon[p] = e.predictions[id], e.tricks[id] or 0
  end
  for k, pl in ipairs(e.trick) do m.trick.plays[k] = {player = self:seatOf(pl.player), card = card(pl.card), high = pl.high} end
  m.phase, m.turn = e.phase, e.turn and self:seatOf(e.turn)
  return {{type = "snapshot"}}
end

---------------------------------------------------------------- come il flusso locale

function NetFlow:waitingHuman()
  local m = self.mano
  if not m or self.watching or self.sent or self.seq:busy() or m.turn ~= 1 then return nil end
  if m.phase == "predict" or m.phase == "play" then return m.phase end
end

function NetFlow:timeLeft()
  return self:waitingHuman() and self.left or nil
end

function NetFlow:update(dt)
  for _, e in ipairs(self.take()) do
    -- la copia si aggiorna quando tocca all'evento, non quando arriva
    self.seq:add(function(done)
      local h = E[e.type]
      local evs = h and (self.mano or e.players or e.type == "matchEnd") and h(self, e) or {}
      local i = 0
      local function nextEvent()
        i = i + 1
        if evs[i] then self.onEvent(evs[i], nextEvent) else done() end
      end
      nextEvent()
    end)
  end
  self.seq:update(dt)
  if self.left and not self.seq:busy() then
    self.left = math.max(0, self.left - dt)
    if self.left <= 0 and self:waitingHuman() then
      self.sent = true
      self.sendMsg({t = "auto"})
    end
  end
end

local function answer(self, phase, msg)
  if self:waitingHuman() ~= phase then return false end
  self.sent = true
  self.sendMsg(msg)
  return true
end

function NetFlow:predict(n) return answer(self, "predict", {t = "predict", n = n}) end
function NetFlow:play(id, high) return answer(self, "play", {t = "play", card = id, high = high}) end
function NetFlow:useBaro() return nil end
function NetFlow:useRipensamento() return false end

return NetFlow

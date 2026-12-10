-- Motore di una mano di Bisca (spec 7.2–7.5).
-- Giocatori 1..n, 1 = umano; il senso antiorario è l'indice crescente.
-- Ogni azione restituisce una lista di eventi per la scena, oppure nil, errore.

local Cards = require("src.core.cards")
local Rng = require("src.core.rng")

local Mano = {}
Mano.__index = Mano

function Mano.new(opts)
  local m = setmetatable({}, Mano)
  m.nPlayers = opts.nPlayers
  m.dealer = opts.dealer
  m.handSize = opts.handSize
  m.rng = opts.rng
  m.rules = opts.rules or {}
  m.presetHands = opts.hands
  m.hands, m.predictions, m.tricksWon, m.captured = {}, {}, {}, {}
  for p = 1, m.nPlayers do
    m.hands[p] = {}
    m.tricksWon[p] = 0
    m.captured[p] = {}
  end
  m.trick = nil
  m.trickLog = {}
  m.played = {}
  m.phase = "deal"
  m.turn = nil
  m.order = {}
  for i = 1, m.nPlayers do
    m.order[i] = (m.dealer + i - 1) % m.nPlayers + 1
  end
  m.predIndex = 1
  return m
end

function Mano:nextPlayer(p)
  return p % self.nPlayers + 1
end

function Mano:predictionOrder()
  local o = {}
  for i, p in ipairs(self.order) do o[i] = p end
  return o
end

function Mano:deal()
  local events = {}
  local n, k = self.nPlayers, self.handSize
  if self.presetHands then
    for round = 1, k do
      for i = 1, n do
        local p = self.order[i]
        local c = self.presetHands[p][round]
        self.hands[p][round] = c
        events[#events + 1] = {type = "deal", player = p, card = c}
      end
    end
  else
    local deck = Rng.shuffle(Cards.deck(), self.rng)
    local idx = 1
    for _ = 1, k do
      for i = 1, n do
        local p = self.order[i]
        local c = deck[idx]
        idx = idx + 1
        self.hands[p][#self.hands[p] + 1] = c
        events[#events + 1] = {type = "deal", player = p, card = c}
      end
    end
  end
  self.phase = "predict"
  self.predIndex = 1
  self.turn = self.order[1]
  return events
end

-- Il numero che l'ultimo a parlare (il mazziere) non può dire: quello che
-- porterebbe la somma delle previsioni pari alle carte in mano. Se gli altri
-- l'hanno già superata è negativo, cioè nessun vincolo.
-- Con una carta sola si dice se si prende (1) o no (0): se nessuno prende non
-- può prendere, se almeno uno prende deve prendere.
function Mano.lastForbidden(handSize, sum)
  if handSize == 1 then return sum == 0 and 1 or 0 end
  return handSize - sum
end

-- Le previsioni possibili per il posto p; vale anche per la copia in rete
-- (src/net/netflow.lua), che ha gli stessi campi.
function Mano.legalPredictions(m, p)
  local forbidden
  if p == m.dealer then
    local sum = 0
    for q, v in pairs(m.predictions) do
      if q ~= p then sum = sum + v end
    end
    forbidden = Mano.lastForbidden(m.handSize, sum)
  end
  local list = {}
  for v = 0, m.handSize do
    if v ~= forbidden then list[#list + 1] = v end
  end
  return list
end

function Mano:predict(p, n)
  if self.phase ~= "predict" then return nil, "non è la fase delle previsioni" end
  if p ~= self.turn then return nil, "non è il tuo turno" end
  local ok = false
  for _, v in ipairs(self:legalPredictions(p)) do
    if v == n then ok = true end
  end
  if not ok then return nil, "previsione non valida" end
  self.predictions[p] = n
  local events = {{type = "predict", player = p, value = n}}
  self.predIndex = self.predIndex + 1
  if self.predIndex > self.nPlayers then
    self.phase = "play"
    local leader = self.order[1]
    self.trick = {leader = leader, plays = {}}
    self.turn = leader
    events[#events + 1] = {type = "playPhase", leader = leader}
  else
    self.turn = self.order[self.predIndex]
  end
  return events
end

local function indexOfCard(hand, cardId)
  for i, c in ipairs(hand) do
    if c.id == cardId then return i end
  end
  return nil
end

-- high: solo per l'Asso di Denari, vero se è la più alta, falso se è la più bassa.
function Mano:play(p, cardId, high)
  if self.phase ~= "play" then return nil, "non è la fase di gioco" end
  if p ~= self.turn then return nil, "non è il tuo turno" end
  local hand = self.hands[p]
  local i = indexOfCard(hand, cardId)
  if not i then return nil, "carta non in mano" end
  if not Cards.isChoice(hand[i]) then high = nil
  elseif type(high) ~= "boolean" then return nil, "più alta o più bassa?" end
  local card = table.remove(hand, i)
  self.played[card.id] = true
  local plays = self.trick.plays
  plays[#plays + 1] = {player = p, card = card, high = high}
  local events = {{type = "play", player = p, card = card, high = high}}

  if #plays < self.nPlayers then
    self.turn = self:nextPlayer(p)
    return events
  end

  -- presa completa
  local best
  for _, pl in ipairs(plays) do
    if not best or Cards.playStrength(pl, self.rules) > Cards.playStrength(best, self.rules) then
      best = pl
    end
  end
  local winner = best.player
  local cards = {}
  for _, pl in ipairs(plays) do
    cards[#cards + 1] = pl.card
    local cap = self.captured[winner]
    cap[#cap + 1] = pl.card
  end
  self.tricksWon[winner] = self.tricksWon[winner] + 1
  self.trickLog[#self.trickLog + 1] = {
    winner = winner,
    plays = plays,
    winningCard = best.card,
    winnerPlayedLast = plays[#plays].player == winner,
  }
  events[#events + 1] = {type = "trick", winner = winner, cards = cards, winningCard = best.card}

  if #self.trickLog >= self.handSize then
    self.phase = "done"
    self.turn = nil
    self.trick = nil
    local summary = {}
    for q = 1, self.nPlayers do
      summary[q] = {pred = self.predictions[q], tricks = self.tricksWon[q]}
    end
    events[#events + 1] = {type = "manoEnd", summary = summary}
  else
    self.trick = {leader = winner, plays = {}}
    self.turn = winner
  end
  return events
end

function Mano:viewFor(p)
  local v = {
    me = p,
    nPlayers = self.nPlayers,
    handSize = self.handSize,
    played = self.played,
    rules = self.rules,
    trick = self.trick or {leader = nil, plays = {}},
    tricksWon = {},
    predictions = {},
    visible = {},
  }
  for q = 1, self.nPlayers do v.tricksWon[q] = self.tricksWon[q] end
  local hide = self.rules.hidePredictions and p == 1 and self.phase ~= "done"
  for q, val in pairs(self.predictions) do
    if not hide or q == p then v.predictions[q] = val end
  end
  if self.handSize == 1 then
    for q = 1, self.nPlayers do
      if q ~= p and self.hands[q][1] then v.visible[q] = self.hands[q][1] end
    end
  else
    v.hand = {}
    for i, c in ipairs(self.hands[p]) do v.hand[i] = c end
  end
  return v
end

function Mano:changePrediction(p, delta)
  if self.phase ~= "play" or #self.trickLog < 1 then return false end
  local cur = self.predictions[p]
  if not cur then return false end
  local nv = cur + delta
  if nv < 0 or nv > self.handSize then return false end
  self.predictions[p] = nv
  return true
end

return Mano

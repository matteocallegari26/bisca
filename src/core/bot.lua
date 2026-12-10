-- IA dei bot (spec sezione 11). Giocano per centrare la propria previsione
-- e conoscono solo ciò che la vista (mano:viewFor) permette di vedere.

local Cards = require("src.core.cards")
local Config = require("src.core.config")

local Bot = {}

function Bot.levelForGiro(giro)
  local lvl = Config.botLevels[1]
  for _, l in ipairs(Config.botLevels) do
    if giro >= l.fromGiro then lvl = l end
  end
  return lvl
end

function Bot.level(name)
  for _, l in ipairs(Config.botLevels) do
    if l.name == name then return l end
  end
  return Config.botLevels[1]
end

-- Carte che il bot non conosce (possibili carte avversarie).
local function unknownCards(view, level)
  local known = {}
  for _, c in ipairs(view.hand or {}) do known[c.id] = true end
  for _, c in pairs(view.visible or {}) do known[c.id] = true end
  for _, pl in ipairs((view.trick and view.trick.plays) or {}) do known[pl.card.id] = true end
  if level.counts then
    for id in pairs(view.played or {}) do known[id] = true end
  end
  local list = {}
  for id = 1, 40 do
    if not known[id] then list[#list + 1] = Cards.byId[id] end
  end
  return list
end

local function bestOnTable(view)
  local best
  for _, pl in ipairs((view.trick and view.trick.plays) or {}) do
    local s = Cards.playStrength(pl, view.rules)
    if not best or s > best then best = s end
  end
  return best
end

-- Numero (eventualmente pesato) di avversari che devono ancora giocare nella presa.
local function opponentsToPlay(view, level, asLeader)
  local playedBy = {}
  if not asLeader then
    for _, pl in ipairs((view.trick and view.trick.plays) or {}) do playedBy[pl.player] = true end
  end
  local opp = 0
  for q = 1, view.nPlayers do
    if q ~= view.me and not playedBy[q] then
      local w = 1
      if level.readsPredictions then
        local pred = view.predictions and view.predictions[q]
        local won = view.tricksWon and view.tricksWon[q] or 0
        if pred and won >= pred then w = 0.5 end
      end
      opp = opp + w
    end
  end
  return opp
end

-- L'Asso di Denari prende quando vuole; in mano ad altri è una minaccia a metà.
local function winProbImpl(card, view, level, asLeader)
  if Cards.isChoice(card) then return 1 end
  local s = Cards.strength(card, view.rules)
  if not asLeader then
    local best = bestOnTable(view)
    if best and best > s then return 0 end
  end
  local U = unknownCards(view, level)
  local q = 0
  if #U > 0 then
    local stronger = 0
    for _, c in ipairs(U) do
      if Cards.isChoice(c) then stronger = stronger + 0.5
      elseif Cards.strength(c, view.rules) > s then stronger = stronger + 1 end
    end
    q = stronger / #U
  end
  local opp = opponentsToPlay(view, level, asLeader)
  if opp <= 0 then return 1 end
  return (1 - q) ^ opp
end

function Bot.winProb(card, view, level)
  return winProbImpl(card, view, level, false)
end

-- Prese attese con la mano, valutando ogni carta come se aprisse la presa.
-- L'Asso di Denari aggiusta il conto di una presa in più o in meno: vale mezza.
function Bot.estimate(view, level)
  local sum = 0
  for _, c in ipairs(view.hand or {}) do
    sum = sum + (Cards.isChoice(c) and 0.5 or winProbImpl(c, view, level, true))
  end
  return sum
end

local function nearestLegal(value, legal)
  local best, bestD
  for _, v in ipairs(legal) do
    local d = math.abs(v - value)
    if not bestD or d < bestD or (d == bestD and v < best) then best, bestD = v, d end
  end
  return best
end

function Bot.predict(view, level, rng, legal)
  local base
  if view.hand == nil then
    -- mano da una carta: la propria carta è una di quelle non visibili
    local maxVisible = -1
    local visibleIds = {}
    for q, c in pairs(view.visible or {}) do
      visibleIds[c.id] = true
      -- chi ha l'Asso di Denari prende di sicuro, se non ha detto di no
      local s = Cards.playStrength({card = c, high = (view.predictions or {})[q] ~= 0}, view.rules)
      if s > maxVisible then maxVisible = s end
    end
    local total, stronger = 0, 0
    for id = 1, 40 do
      if not visibleIds[id] then
        total = total + 1
        local mine = Cards.playStrength({card = Cards.byId[id], high = true}, view.rules)
        if mine > maxVisible then stronger = stronger + 1 end
      end
    end
    local p = total > 0 and stronger / total or 0
    base = p > 0.5 and 1 or 0
  else
    base = math.floor(Bot.estimate(view, level) + 0.5)
  end
  if level.noise > 0 and rng:random() < level.noise then
    base = base + (rng:random(0, 1) == 0 and -1 or 1)
  end
  base = math.max(0, math.min(view.handSize, base))
  return nearestLegal(base, legal)
end

local function need(view)
  return (view.predictions[view.me] or 0) - (view.tricksWon[view.me] or 0)
end

-- Con l'Asso di Denari in mano: quando conviene giocarlo.
local function playsAce(others, view, level)
  local left, best = need(view), bestOnTable(view)
  if #others == 0 then return true end
  local top, low
  for _, c in ipairs(others) do
    local s = Cards.strength(c, view.rules)
    if not top or s > Cards.strength(top, view.rules) then top = c end
    if not low or s < Cards.strength(low, view.rules) then low = c end
  end
  if left <= 0 then
    -- non deve prendere: lo usa solo se le altre rischiano di farlo prendere
    if best then return Cards.strength(low, view.rules) > best end
    return winProbImpl(low, view, level, true) > 0.2
  end
  -- deve prendere: lo usa se le altre non bastano
  if best then return left > #others and Cards.strength(top, view.rules) < best end
  return winProbImpl(top, view, level, true) < 0.5
end

local function chooseCard(view, level, rng)
  local hand = view.hand
  if level.noise > 0 and rng:random() < level.noise then
    return hand[rng:random(1, #hand)].id
  end
  local rules = view.rules
  local sorted, ace = {}, nil
  for _, c in ipairs(hand) do
    if Cards.isChoice(c) then ace = c else sorted[#sorted + 1] = c end
  end
  if ace and playsAce(sorted, view, level) then return ace.id end
  table.sort(sorted, function(a, b) return Cards.strength(a, rules) < Cards.strength(b, rules) end)
  local lowest, strongest = sorted[1], sorted[#sorted]

  local left = need(view)
  local best = bestOnTable(view)
  local following = best ~= nil

  if left >= #hand then
    return strongest.id
  elseif left > 0 then
    if following then
      for _, c in ipairs(sorted) do
        if Cards.strength(c, rules) > best then return c.id end
      end
      return lowest.id
    end
    for _, c in ipairs(sorted) do
      if winProbImpl(c, view, level, true) >= 0.5 then return c.id end
    end
    return strongest.id
  else
    if following then
      for i = #sorted, 1, -1 do
        if Cards.strength(sorted[i], rules) < best then return sorted[i].id end
      end
      return lowest.id
    end
    return lowest.id
  end
end

-- La carta da giocare (id) e, se è l'Asso di Denari, se è la più alta: lo è
-- quando al bot servono ancora prese. nil se non vede la propria mano.
function Bot.choosePlay(view, level, rng)
  local hand = view.hand
  if not hand or #hand == 0 then return nil end
  local id = #hand == 1 and hand[1].id or chooseCard(view, level, rng)
  if Cards.isChoice(Cards.byId[id]) then return id, need(view) > 0 end
  return id
end

-- Come choosePlay, anche nella mano da una carta: lì si gioca l'unica che c'è.
function Bot.move(view, level, rng, hand)
  if view.hand then return Bot.choosePlay(view, level, rng) end
  if Cards.isChoice(hand[1]) then return hand[1].id, need(view) > 0 end
  return hand[1].id
end

return Bot

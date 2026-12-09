-- I 22 jolly (spec sezione 9).
-- Hook:
--   onCard(card, ctx, state)  -> effect|nil   fase carte (solo effetti "+")
--   onScore(ctx, state)       -> effect|nil   fase jolly, da sinistra a destra
--   onManoEnd(ctx, state)     -> reward|nil   dopo ogni mano (può modificare state)
--   onMiss(ctx, state)        -> {cancelLives = true}|nil
--   onGiroStart(state)
--   passive = "baro"|"indovino"|"specchietto"|"ripensamento"
-- effect = {fiches?, molt?, xmolt?}; reward = {coins?, lives?}

local Cards = require("src.core.cards")
local I18n = require("src.i18n")

local Jokers = {}

local function suitCounter(suit, effect)
  return function(card)
    if card.suit == suit then return effect end
  end
end

Jokers.defs = {
  {id = "tesoriere", rarity = "comune",
   onCard = suitCounter(4, {fiches = 5})},
  {id = "coppiere", rarity = "comune",
   onCard = suitCounter(3, {fiches = 5})},
  {id = "spadaccino", rarity = "comune",
   onCard = suitCounter(2, {molt = 1})},
  {id = "boscaiolo", rarity = "comune",
   onCard = suitCounter(1, {molt = 1})},
  {id = "avido", rarity = "comune",
   onManoEnd = function(ctx)
     if ctx.tricksWon > 0 then return {coins = ctx.tricksWon} end
   end},
  {id = "zero", rarity = "comune",
   onScore = function(ctx)
     if ctx.predicted == 0 then return {molt = 4} end
   end},
  {id = "gemello", rarity = "comune",
   onScore = function(ctx)
     if ctx.handSize == 2 then return {xmolt = 2} end
   end},
  {id = "ritardatario", rarity = "comune",
   onScore = function(ctx)
     local k = 0
     for _, t in ipairs(ctx.wonTricks) do
       if t.winnerPlayedLast then k = k + 1 end
     end
     if k > 0 then return {fiches = 15 * k} end
   end},
  {id = "indovino", rarity = "comune",
   passive = "indovino"},
  {id = "oste", rarity = "noncomune",
   onManoEnd = function(ctx)
     if ctx.hit and ctx.predicted == 0 and ctx.tricksWon == 0 then return {lives = 1} end
   end},
  {id = "baro", rarity = "noncomune",
   passive = "baro"},
  {id = "sommelier", rarity = "noncomune",
   onScore = function(ctx)
     if ctx.handSize == 1 then return {xmolt = 3} end
   end},
  {id = "banchiere", rarity = "noncomune",
   onScore = function(ctx)
     local k = math.floor((ctx.coins or 0) / 5)
     if k > 0 then return {molt = k} end
   end},
  {id = "serie", rarity = "noncomune",
   onScore = function(_, state)
     return {molt = (state.streak or 0) + 1}
   end,
   onManoEnd = function(ctx, state)
     if ctx.hit then state.streak = (state.streak or 0) + 1 else state.streak = 0 end
   end},
  {id = "collezionista", rarity = "noncomune",
   onScore = function(_, state)
     return {fiches = (state.bonus or 0) + 4}
   end,
   onManoEnd = function(ctx, state)
     if ctx.hit then state.bonus = (state.bonus or 0) + 4 end
   end},
  {id = "ribaltone", rarity = "noncomune",
   onScore = function(ctx)
     local k = 0
     for _, t in ipairs(ctx.wonTricks) do
       if t.winningCard and t.winningCard.suit == 1 then k = k + 1 end
     end
     if k > 0 then return {xmolt = 1.5 ^ k} end
   end},
  {id = "ritrattista", rarity = "noncomune",
   onCard = function(card)
     if Cards.isFigure(card) then return {fiches = 10} end
   end},
  {id = "cappotto", rarity = "raro",
   onScore = function(ctx)
     if ctx.predicted == ctx.handSize and ctx.tricksWon == ctx.handSize then return {xmolt = 3} end
   end},
  {id = "salvagente", rarity = "raro",
   onMiss = function(_, state)
     if not state.used then
       state.used = true
       return {cancelLives = true}
     end
   end,
   onGiroStart = function(state) state.used = false end},
  {id = "specchio", rarity = "raro"},   -- effetto in Jokers.scoringSource
  {id = "specchietto", rarity = "raro",
   passive = "specchietto"},
  {id = "ripensamento", rarity = "raro",
   passive = "ripensamento",
   onGiroStart = function(state) state.used = false end},
}

Jokers.byId = {}
for _, d in ipairs(Jokers.defs) do Jokers.byId[d.id] = d end

-- Nome, effetto e rarità nella lingua scelta (src/lang).
function Jokers.name(id) return I18n.t("joker." .. id .. ".name") end
function Jokers.desc(id) return I18n.t("joker." .. id .. ".desc") end
function Jokers.rarityName(id) return I18n.t("rarity." .. Jokers.byId[id].rarity) end

function Jokers.newInstance(id)
  return {id = id, state = {}}
end

-- Jolly attivi in ordine: {{inst, index}...}; con il Ladro si salta il primo.
function Jokers.active(jokers, rules)
  local list = {}
  for i, inst in ipairs(jokers or {}) do
    if not (i == 1 and rules and rules.disableLeftJoker) then
      list[#list + 1] = {inst = inst, index = i}
    end
  end
  return list
end

function Jokers.passive(jokers, rules, name)
  for _, a in ipairs(Jokers.active(jokers, rules)) do
    local def = Jokers.byId[a.inst.id]
    if def and def.passive == name then return a.inst end
  end
  return nil
end

-- Definizione e stato effettivi per il punteggio (Lo Specchio copia il vicino destro).
function Jokers.scoringSource(jokers, index)
  local inst = jokers[index]
  local def = Jokers.byId[inst.id]
  if inst.id == "specchio" then
    local right = jokers[index + 1]
    if right and right.id ~= "specchio" then
      return Jokers.byId[right.id], right.state
    end
    return nil, nil
  end
  return def, inst.state
end

return Jokers

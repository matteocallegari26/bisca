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

local Jokers = {}

local function suitCounter(suit, effect)
  return function(card)
    if card.suit == suit then return effect end
  end
end

Jokers.defs = {
  {id = "tesoriere", name = "Il Tesoriere", rarity = "comune",
   desc = "Ogni Denari catturato: +5 fiches",
   onCard = suitCounter(4, {fiches = 5})},
  {id = "coppiere", name = "Il Coppiere", rarity = "comune",
   desc = "Ogni Coppe catturata: +5 fiches",
   onCard = suitCounter(3, {fiches = 5})},
  {id = "spadaccino", name = "Lo Spadaccino", rarity = "comune",
   desc = "Ogni Spade catturata: +1 molt",
   onCard = suitCounter(2, {molt = 1})},
  {id = "boscaiolo", name = "Il Boscaiolo", rarity = "comune",
   desc = "Ogni Bastoni catturato: +1 molt",
   onCard = suitCounter(1, {molt = 1})},
  {id = "avido", name = "L'Avido", rarity = "comune",
   desc = "+1 moneta per ogni presa fatta, anche se sbagli la previsione",
   onManoEnd = function(ctx)
     if ctx.tricksWon > 0 then return {coins = ctx.tricksWon} end
   end},
  {id = "zero", name = "Lo Zero", rarity = "comune",
   desc = "Previsione 0 centrata: +4 molt",
   onScore = function(ctx)
     if ctx.predicted == 0 then return {molt = 4} end
   end},
  {id = "gemello", name = "Il Gemello", rarity = "comune",
   desc = "Nella mano da 2 carte: ×2 molt",
   onScore = function(ctx)
     if ctx.handSize == 2 then return {xmolt = 2} end
   end},
  {id = "ritardatario", name = "Il Ritardatario", rarity = "comune",
   desc = "Ogni presa vinta giocando per ultimo: +15 fiches",
   onScore = function(ctx)
     local k = 0
     for _, t in ipairs(ctx.wonTricks) do
       if t.winnerPlayedLast then k = k + 1 end
     end
     if k > 0 then return {fiches = 15 * k} end
   end},
  {id = "indovino", name = "L'Indovino", rarity = "comune",
   desc = "Durante la previsione ti dice quante prese stimerebbe un bot esperto",
   passive = "indovino"},
  {id = "oste", name = "L'Oste", rarity = "noncomune",
   desc = "Prevedi 0 e fai 0: +1 vita",
   onManoEnd = function(ctx)
     if ctx.hit and ctx.predicted == 0 and ctx.tricksWon == 0 then return {lives = 1} end
   end},
  {id = "baro", name = "Il Baro", rarity = "noncomune",
   desc = "Una volta per mano, clicca un bot per scoprire una sua carta",
   passive = "baro"},
  {id = "sommelier", name = "Il Sommelier", rarity = "noncomune",
   desc = "Nella mano da 1 carta: ×3 molt",
   onScore = function(ctx)
     if ctx.handSize == 1 then return {xmolt = 3} end
   end},
  {id = "banchiere", name = "Il Banchiere", rarity = "noncomune",
   desc = "+1 molt ogni 5 monete possedute",
   onScore = function(ctx)
     local k = math.floor((ctx.coins or 0) / 5)
     if k > 0 then return {molt = k} end
   end},
  {id = "serie", name = "La Serie", rarity = "noncomune",
   desc = "+1 molt per ogni mano centrata di fila; torna a 0 quando sbagli",
   onScore = function(_, state)
     return {molt = (state.streak or 0) + 1}
   end,
   onManoEnd = function(ctx, state)
     if ctx.hit then state.streak = (state.streak or 0) + 1 else state.streak = 0 end
   end},
  {id = "collezionista", name = "Il Collezionista", rarity = "noncomune",
   desc = "Guadagna +4 fiches permanenti ogni volta che centri una previsione",
   onScore = function(_, state)
     return {fiches = (state.bonus or 0) + 4}
   end,
   onManoEnd = function(ctx, state)
     if ctx.hit then state.bonus = (state.bonus or 0) + 4 end
   end},
  {id = "ribaltone", name = "Il Ribaltone", rarity = "noncomune",
   desc = "Ogni presa vinta con un Bastoni: ×1,5 molt",
   onScore = function(ctx)
     local k = 0
     for _, t in ipairs(ctx.wonTricks) do
       if t.winningCard and t.winningCard.suit == 1 then k = k + 1 end
     end
     if k > 0 then return {xmolt = 1.5 ^ k} end
   end},
  {id = "ritrattista", name = "Il Ritrattista", rarity = "noncomune",
   desc = "Ogni figura (Cavallo, Fante, Re) catturata: +10 fiches",
   onCard = function(card)
     if Cards.isFigure(card) then return {fiches = 10} end
   end},
  {id = "cappotto", name = "Il Cappotto", rarity = "raro",
   desc = "Prevedi e fai tutte le prese della mano: ×3 molt",
   onScore = function(ctx)
     if ctx.predicted == ctx.handSize and ctx.tricksWon == ctx.handSize then return {xmolt = 3} end
   end},
  {id = "salvagente", name = "Il Salvagente", rarity = "raro",
   desc = "La prima previsione sbagliata di ogni giro non toglie vite",
   onMiss = function(_, state)
     if not state.used then
       state.used = true
       return {cancelLives = true}
     end
   end,
   onGiroStart = function(state) state.used = false end},
  {id = "specchio", name = "Lo Specchio", rarity = "raro",
   desc = "Copia l'effetto di punteggio del jolly alla sua destra"},
  {id = "specchietto", name = "Lo Specchietto", rarity = "raro",
   desc = "Nella mano da 1 carta vedi la tua carta",
   passive = "specchietto"},
  {id = "ripensamento", name = "Il Ripensamento", rarity = "raro",
   desc = "Una volta per giro, dopo la prima presa, cambi la tua previsione di ±1",
   passive = "ripensamento",
   onGiroStart = function(state) state.used = false end},
}

Jokers.byId = {}
for _, d in ipairs(Jokers.defs) do Jokers.byId[d.id] = d end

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

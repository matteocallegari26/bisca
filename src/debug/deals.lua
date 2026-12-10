-- Distribuzioni pilotate, per i test e per il giro delle schermate.
local Rng = require("src.core.rng")
local Cards = require("src.core.cards")
local Run = require("src.core.run")

local Deals = {}

-- L'Asso di Denari va sempre al posto indicato, il resto è a caso.
function Deals.ace(run, seat)
  run.newMano = function(r)
    local m = Run.newMano(r)
    local deck, hands = {}, {}
    for _, c in ipairs(Rng.shuffle(Cards.deck(), r.rng)) do
      if not Cards.isChoice(c) then deck[#deck + 1] = c end
    end
    for p = 1, m.nPlayers do
      hands[p] = {}
      for k = 1, m.handSize do hands[p][k] = table.remove(deck) end
    end
    hands[seat][1] = Cards.get(4, 1)
    m.presetHands = hands
    return m
  end
  return run
end

return Deals

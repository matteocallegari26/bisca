-- Carte del mazzo da 40 (spec 7.1).
-- suit: 1 Bastoni, 2 Spade, 3 Coppe, 4 Denari (dal più basso)
-- rank: 1 Asso .. 7, 8 Cavallo, 9 Fante, 10 Re (dal più basso)

local Cards = {}

Cards.SUIT_NAMES = {"Bastoni", "Spade", "Coppe", "Denari"}
Cards.RANK_NAMES = {"Asso", "2", "3", "4", "5", "6", "7", "Cavallo", "Fante", "Re"}

Cards.byId = {}
for suit = 1, 4 do
  for rank = 1, 10 do
    local id = (suit - 1) * 10 + rank
    Cards.byId[id] = {id = id, suit = suit, rank = rank}
  end
end

function Cards.get(suit, rank)
  return Cards.byId[(suit - 1) * 10 + rank]
end

function Cards.deck()
  local d = {}
  for id = 1, 40 do d[id] = Cards.byId[id] end
  return d
end

function Cards.strength(card, rules)
  local s = card.suit
  if rules and rules.reversedSuits then s = 5 - s end
  return (s - 1) * 10 + (card.rank - 1)
end

function Cards.isFigure(card)
  return card.rank >= 8
end

function Cards.fiches(card, rules)
  if rules and rules.figuresZero and Cards.isFigure(card) then return 0 end
  return card.rank
end

function Cards.name(card)
  return Cards.RANK_NAMES[card.rank] .. " di " .. Cards.SUIT_NAMES[card.suit]
end

function Cards.strengthLabel(card, rules)
  return "forza " .. (Cards.strength(card, rules) + 1) .. "/40"
end

return Cards

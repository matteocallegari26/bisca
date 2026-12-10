-- Carte del mazzo da 40 (spec 7.1).
-- suit: 1 Bastoni, 2 Spade, 3 Coppe, 4 Denari (dal più basso)
-- rank: 1 Asso .. 7, 8 Cavallo, 9 Fante, 10 Re (dal più basso)

local Cards = {}

local I18n = require("src.i18n")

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

-- L'Asso di Denari: chi lo gioca sceglie se è la più alta o la più bassa.
function Cards.isChoice(card)
  return card.suit == 4 and card.rank == 1
end

-- Forza di una carta giocata. L'Asso di Denari batte tutte le altre (high) o
-- perde contro tutte, con qualunque ordine dei semi.
function Cards.playStrength(play, rules)
  if play.high ~= nil and Cards.isChoice(play.card) then return play.high and 100 or -1 end
  return Cards.strength(play.card, rules)
end

-- I quattro semi dal più forte al più debole.
function Cards.suitOrder(rules)
  if rules and rules.reversedSuits then return {1, 2, 3, 4} end
  return {4, 3, 2, 1}
end

function Cards.isFigure(card)
  return card.rank >= 8
end

function Cards.fiches(card, rules)
  if rules and rules.figuresZero and Cards.isFigure(card) then return 0 end
  return card.rank
end

-- Nomi nella lingua scelta (src/lang): semi, valori, carta intera.
function Cards.suitName(suit)
  return I18n.t("suit." .. suit)
end

function Cards.rankName(rank)
  if rank >= 2 and rank <= 7 then return tostring(rank) end
  return I18n.t("rank." .. rank)
end

function Cards.name(card)
  return I18n.t("card.name", {rank = Cards.rankName(card.rank), suit = Cards.suitName(card.suit)})
end

-- high: che cosa è stato scelto per l'Asso di Denari (nil se non è ancora giocato).
function Cards.strengthLabel(card, rules, high)
  if Cards.isChoice(card) then
    return I18n.t(high == nil and "card.choice" or high and "card.highest" or "card.lowest")
  end
  return I18n.t("card.strength", {n = Cards.strength(card, rules) + 1})
end

return Cards

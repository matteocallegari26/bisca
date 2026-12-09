local T = require("tests.runner"); local S = require("src.core.scoring")
local J = require("src.core.jokers"); local C = require("src.core.cards")
local function g(s, r) return C.get(s, r) end
local function js(...) local t = {}; for i, id in ipairs({...}) do t[i] = J.newInstance(id) end; return t end
local function ctx(o) o.rules = o.rules or {}; o.captured = o.captured or {}; o.wonTricks = o.wonTricks or {}; o.coins = o.coins or 0; o.hit = true; return o end
T.describe("scoring", function()
  T.it("base: 10 + valore carte catturate, molt 1 + previste", function()
    local r = S.compute(ctx{predicted = 2, tricksWon = 2, handSize = 4, captured = {g(3,10), g(2,7), g(1,1), g(4,3)}}, {})
    T.eq(r.fiches, 31); T.eq(r.molt, 3); T.eq(r.total, 93); T.eq(r.steps[1].kind, "base"); T.eq(#r.steps, 5)
    T.eq(r.steps[5].fiches, 31); T.eq(r.steps[5].molt, 3)
  end)
  T.it("previsione 0 centrata vale 10", function() T.eq(S.compute(ctx{predicted = 0, tricksWon = 0, handSize = 3}, {}).total, 10) end)
  T.it("jolly per carta", function()
    local cap = {g(4,2), g(4,3), g(2,1), g(1,1)}
    T.eq(S.compute(ctx{predicted = 1, tricksWon = 1, handSize = 3, captured = cap}, js("tesoriere")).fiches, 10 + 7 + 10)
    T.eq(S.compute(ctx{predicted = 1, tricksWon = 1, handSize = 3, captured = cap}, js("spadaccino")).molt, 3)
    T.eq(S.compute(ctx{predicted = 1, tricksWon = 1, handSize = 3, captured = cap}, js("boscaiolo")).molt, 3)
    T.eq(S.compute(ctx{predicted = 1, tricksWon = 1, handSize = 3, captured = {g(3,2)}}, js("coppiere")).fiches, 10 + 2 + 5)
  end)
  T.it("l'ordine da sinistra a destra conta", function()
    local c = ctx{predicted = 0, tricksWon = 0, handSize = 2}
    T.eq(S.compute(c, js("zero", "gemello")).total, 100)
    T.eq(S.compute(c, js("gemello", "zero")).total, 60)
  end)
  T.it("effetti di fine mano", function()
    T.eq(S.compute(ctx{predicted = 1, tricksWon = 1, handSize = 1}, js("sommelier")).molt, 6)
    T.eq(S.compute(ctx{predicted = 3, tricksWon = 3, handSize = 3}, js("cappotto")).molt, 12)
    T.eq(S.compute(ctx{predicted = 2, tricksWon = 2, handSize = 3}, js("cappotto")).molt, 3)
    T.eq(S.compute(ctx{predicted = 1, tricksWon = 1, handSize = 3, coins = 12}, js("banchiere")).molt, 4)
    local w = {winningCard = g(1,9), winnerPlayedLast = true}
    T.eq(S.compute(ctx{predicted = 2, tricksWon = 2, handSize = 3, wonTricks = {w, w}}, js("ritardatario")).fiches, 40)
    T.eq(S.compute(ctx{predicted = 2, tricksWon = 2, handSize = 3, wonTricks = {w, w}}, js("ribaltone")).molt, 6.75)
    local serie = js("serie"); serie[1].state.streak = 2
    T.eq(S.compute(ctx{predicted = 1, tricksWon = 1, handSize = 3}, serie).molt, 5)
    local coll = js("collezionista"); coll[1].state.bonus = 8
    T.eq(S.compute(ctx{predicted = 0, tricksWon = 0, handSize = 3}, coll).fiches, 22)
  end)
  T.it("Il Ritrattista e Il Tiranno", function()
    local cap = {g(1,10), g(2,8)}
    T.eq(S.compute(ctx{predicted = 1, tricksWon = 1, handSize = 2, captured = cap}, js("ritrattista")).fiches, 10 + 18 + 20)
    T.eq(S.compute(ctx{predicted = 1, tricksWon = 1, handSize = 2, captured = cap, rules = {figuresZero = true}}, js("ritrattista")).fiches, 30)
  end)
  T.it("Lo Specchio copia il jolly a destra; Il Ladro spegne il primo", function()
    local c = ctx{predicted = 0, tricksWon = 0, handSize = 2}
    T.eq(S.compute(c, js("specchio", "gemello")).molt, 4)
    T.eq(S.compute(c, js("gemello", "specchio")).molt, 2)
    T.eq(S.compute(ctx{predicted = 1, tricksWon = 1, handSize = 3, captured = {g(4,2)}}, js("specchio", "tesoriere")).fiches, 10 + 2 + 10)
    c.rules = {disableLeftJoker = true}; T.eq(S.compute(c, js("gemello", "gemello")).molt, 2)
  end)
  T.it("totale arrotondato per difetto", function()
    local wb = {winningCard = g(1,3), winnerPlayedLast = false}; local wd = {winningCard = g(4,1), winnerPlayedLast = false}
    local r = S.compute(ctx{predicted = 2, tricksWon = 2, handSize = 3, wonTricks = {wb, wd}, captured = {g(1,3)}}, js("ribaltone"))
    T.eq(r.fiches, 13); T.eq(r.molt, 4.5); T.eq(r.total, 58)
  end)
  T.it("22 jolly con rarità valide", function()
    T.eq(#J.defs, 22); for _, d in ipairs(J.defs) do T.ok(({comune = 1, noncomune = 1, raro = 1})[d.rarity], d.id); T.ok(J.byId[d.id] == d) end
  end)
  T.it("jolly attivi e passivi", function()
    local list = js("baro", "gemello")
    T.eq(#J.active(list, {}), 2); T.eq(#J.active(list, {disableLeftJoker = true}), 1)
    T.ok(J.passive(list, {}, "baro") == list[1]); T.eq(J.passive(list, {disableLeftJoker = true}, "baro"), nil)
  end)
end)

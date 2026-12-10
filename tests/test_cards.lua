local T = require("tests.runner")
local C = require("src.core.cards")

T.describe("cards", function()
  T.it("mazzo e ordine di forza", function()
    T.eq(#C.deck(), 40)
    T.eq(C.strength(C.get(1, 1)), 0)                               -- Asso di Bastoni
    T.eq(C.strength(C.get(4, 10)), 39)                             -- Re di Denari
    T.ok(C.strength(C.get(2, 2)) > C.strength(C.get(1, 7)))        -- il seme conta più del valore
    T.ok(C.strength(C.get(1, 9)) > C.strength(C.get(1, 8)))        -- Fante > Cavallo
  end)
  T.it("la scala dei semi va dal più forte al più debole e segue il Rovescio", function()
    T.eq(C.suitOrder(), {4, 3, 2, 1}); T.eq(C.suitOrder({}), {4, 3, 2, 1}); T.eq(C.suitOrder{reversedSuits = true}, {1, 2, 3, 4})
    for _, rules in ipairs({{}, {reversedSuits = true}}) do
      local o = C.suitOrder(rules)
      for i = 1, 3 do T.ok(C.strength(C.get(o[i], 1), rules) > C.strength(C.get(o[i + 1], 10), rules)) end
    end
  end)
  T.it("il Rovescio inverte i semi", function()
    T.eq(C.strength(C.get(1, 10), {reversedSuits = true}), 39)
    T.eq(C.strength(C.get(4, 1), {reversedSuits = true}), 0)
  end)
  T.it("fiches e figure", function()
    T.eq(C.fiches(C.get(3, 1)), 1); T.eq(C.fiches(C.get(3, 8)), 8); T.eq(C.fiches(C.get(3, 10)), 10)
    T.ok(C.isFigure(C.get(1, 8))); T.ok(not C.isFigure(C.get(1, 7)))
    T.eq(C.fiches(C.get(2, 9), {figuresZero = true}), 0)
    T.eq(C.fiches(C.get(2, 7), {figuresZero = true}), 7)
  end)
  T.it("nomi in italiano", function()
    T.eq(C.name(C.get(3, 9)), "Fante di Coppe")
    T.eq(C.name(C.get(1, 1)), "Asso di Bastoni")
    T.eq(C.name(C.get(4, 7)), "7 di Denari")
    T.eq(C.strengthLabel(C.get(3, 9)), "forza 29/40")
  end)
  T.it("id, byId e oggetti condivisi", function()
    local c = C.get(3, 9)
    T.eq(c.id, 29); T.ok(C.byId[29] == c); T.ok(C.get(3, 9) == c)
    local seen = {}
    for _, d in ipairs(C.deck()) do T.ok(not seen[d.id]); seen[d.id] = true end
  end)
end)

local T = require("tests.runner")
local Rng = require("src.core.rng")

T.describe("rng", function()
  T.it("stesso seme, stesso mescolamento; è una permutazione", function()
    local a, b = {1, 2, 3, 4, 5, 6, 7, 8}, {1, 2, 3, 4, 5, 6, 7, 8}
    Rng.shuffle(a, Rng.new(42)); Rng.shuffle(b, Rng.new(42)); T.eq(a, b)
    table.sort(a); T.eq(a, {1, 2, 3, 4, 5, 6, 7, 8})
  end)
  T.it("scelta pesata rispetta i pesi", function()
    local rng = Rng.new(7)
    local items = {{n = "a", w = 0}, {n = "b", w = 1}}
    for _ = 1, 50 do T.eq(Rng.weighted(rng, items, function(it) return it.w end).n, "b") end
  end)
  T.it("boss: 8 definizioni con regole", function()
    local B = require("src.core.bosses")
    T.eq(#B.defs, 8)
    T.eq(B.byId.rovescio.rules.reversedSuits, true); T.eq(B.byId.notaio.rules.notaio, true)
    T.eq(B.byId.nebbia.rules.hidePredictions, true); T.eq(B.byId.buio.rules.blindPredict, true)
    T.eq(B.byId.ladro.rules.disableLeftJoker, true); T.eq(B.byId.tiranno.rules.figuresZero, true)
    T.eq(B.byId.strozzino.rules.missCoinPenalty, 3); T.eq(B.byId.fretta.rules.timer, 8)
  end)
end)

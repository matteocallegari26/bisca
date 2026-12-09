local T = require("tests.runner"); local JokerInfo = require("src.ui.joker_info"); local Run = require("src.core.run")
local Jokers = require("src.core.jokers"); local Bosses = require("src.core.bosses")
local function has(text, part) return text:find(part, 1, true) ~= nil end
T.describe("info dei jolly", function()
T.it("nome, effetto e contatore della Serie e del Collezionista", function()
  local r = Run.new{seed = 1}
  local serie = Jokers.newInstance("serie"); serie.state.streak = 3
  local coll = Jokers.newInstance("collezionista"); coll.state.bonus = 12
  r.jokers = {serie, coll}
  local a = JokerInfo.text(serie, 1, r)
  T.ok(has(a, "La Serie")); T.ok(has(a, Jokers.byId.serie.desc)); T.ok(has(a, "Serie attuale: 3"))
  T.ok(has(JokerInfo.text(coll, 2, r), "Totale: +12 fiches"))
  T.ok(has(JokerInfo.text(Jokers.newInstance("avido"), 1, r), "L'Avido"))
end)
T.it("con Il Ladro il primo jolly a sinistra risulta disattivato", function()
  local r = Run.new{seed = 1}; r.boss = Bosses.byId.ladro
  r.jokers = {Jokers.newInstance("avido"), Jokers.newInstance("zero")}
  T.ok(has(JokerInfo.text(r.jokers[1], 1, r), "Disattivato dal Ladro"))
  T.ok(not has(JokerInfo.text(r.jokers[2], 2, r), "Disattivato"))
end)
end)

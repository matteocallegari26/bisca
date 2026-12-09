local T = require("tests.runner"); local Serialize = require("src.core.serialize"); local Record = require("src.core.record")
T.describe("serialize", function()
T.it("codifica sicura", function()
  local t = {a = 1, b = "x\"\n]]", c = {1, 2, {d = true}}, e = 1.5}
  T.eq(Serialize.decode(Serialize.encode(t)), t)
  T.eq(Serialize.decode("garbage{"), nil); T.eq(Serialize.decode("os.exit(1)"), nil); T.eq(Serialize.decode(""), nil)
  T.eq(Serialize.decode(nil), nil); T.eq(Serialize.decode("42"), nil)
end)
T.it("record", function()
  local rec = Record.default(); local r = {score = 500, giro = 4, sorsi = 7}
  local rec2, new = Record.apply(rec, r); T.eq(new, true); T.eq({rec2.bestScore, rec2.bestGiro, rec2.runs, rec2.sorsi}, {500, 4, 1, 7})
  local _, new2 = Record.apply(rec2, {score = 100, giro = 9, sorsi = 1}); T.eq(new2, false)
end)
end)

-- Pacchetto dei salvataggi per il trasferimento: partita in corso e record.
local T = require("tests.runner"); local Bundle = require("src.core.bundle"); local Save = require("src.save")
local Serialize = require("src.core.serialize"); local Run = require("src.core.run")
local function runText(seed) return Serialize.encode(Run.new{seed = seed}:serialize()) end
local function reset() Save.remove("run"); Save.remove("record") end
T.describe("pacchetto dei salvataggi", function()
T.it("record: il meglio dei due, partite e sorsi sommati", function()
  T.eq(Bundle.mergeRecord({bestScore = 900, bestGiro = 3, runs = 2, sorsi = 5}, {bestScore = 400, bestGiro = 7, runs = 1, sorsi = 1}),
       {bestScore = 900, bestGiro = 7, runs = 3, sorsi = 6})
end)
T.it("una partita rovinata non passa il controllo", function()
  T.ok(not Bundle.check({run = "rotto"})); T.ok(not Bundle.check({run = 5})); T.ok(not Bundle.check({record = "{{"}))
  T.ok(Bundle.check({run = runText(1)})); T.ok(Bundle.check({}))
end)
T.it("collect legge i file così come sono; l'impronta cambia se cambiano", function()
  Save.prefix = "test-"; reset()
  T.eq(Bundle.collect(), {})
  Save.writeText("run", runText(2)); Save.write("record", {bestScore = 10, bestGiro = 1, runs = 1, sorsi = 0})
  local b = Bundle.collect(); T.eq(b.run, runText(2)); T.ok(type(b.record) == "string")
  T.eq(Bundle.sum(b), Bundle.sum({run = b.run, record = b.record})); T.ok(Bundle.sum(b) ~= Bundle.sum({run = b.run}))
  T.ok(Bundle.sum(b):match("^%x+$"))
  reset(); Save.prefix = ""
end)
T.it("dopo apply la partita sul disco è identica a quella ricevuta, il record è unito", function()
  Save.prefix = "test-"; reset()
  Save.write("record", {bestScore = 50, bestGiro = 9, runs = 4, sorsi = 2})
  local incoming = {run = runText(3), record = Serialize.encode({bestScore = 80, bestGiro = 2, runs = 1, sorsi = 1})}
  T.ok(Bundle.apply(incoming))
  T.eq(Save.readText("run"), incoming.run)
  T.eq(Save.read("record"), {bestScore = 80, bestGiro = 9, runs = 5, sorsi = 3})
  reset(); Save.prefix = ""
end)
T.it("se chi invia non ha una partita, quella di chi riceve resta", function()
  Save.prefix = "test-"; reset()
  Save.writeText("run", runText(4))
  T.ok(Bundle.apply({record = Serialize.encode({bestScore = 1, bestGiro = 1, runs = 1, sorsi = 0})}))
  T.eq(Save.readText("run"), runText(4))
  reset(); Save.prefix = ""
end)
T.it("clear toglie partita e record", function()
  Save.prefix = "test-"; reset()
  Save.writeText("run", runText(5)); Save.write("record", {bestScore = 1, bestGiro = 1, runs = 1, sorsi = 0})
  Bundle.clear(); T.eq(Save.readText("run"), nil); T.eq(Save.readText("record"), nil)
  Save.prefix = ""
end)
end)

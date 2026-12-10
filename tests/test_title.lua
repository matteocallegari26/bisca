local T = require("tests.runner"); local Title = require("src.ui.title"); local Save = require("src.save"); local Run = require("src.core.run")
local W = require("src.ui.widgets")
local function button(list, label) for _, b in ipairs(list) do if W.label(b) == label then return b end end end
T.describe("titolo", function()
T.it("Gioca con una partita salvata chiede conferma prima di cancellarla", function()
  Save.prefix = "test-"; Save.write("run", Run.new{seed = 1}:serialize())
  local calls = {}; local old = G.startGame; G.startGame = function(c) calls[#calls + 1] = c end
  local t = setmetatable({}, {__index = Title}); t:enter()
  button(t.buttons, "Gioca offline").onClick(); T.eq(#calls, 0); T.ok(t.confirmNew)
  button(t.confirmButtons, "No").onClick(); T.ok(not t.confirmNew); T.eq(#calls, 0)
  button(t.buttons, "Gioca offline").onClick(); t.confirmButtons[1].onClick(); T.eq(calls, {false})
  Save.remove("run")
  t:enter(); button(t.buttons, "Gioca offline").onClick(); T.eq(calls, {false, false})
  G.startGame = old; Save.prefix = ""
end)
end)

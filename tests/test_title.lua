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
T.describe("tasto GitHub", function()
T.it("il tasto GitHub apre il repository", function()
  local opened; local old = love.system.openURL; love.system.openURL = function(u) opened = u end
  local t = setmetatable({}, {__index = Title}); t:enter()
  T.ok(t.githubButton); local found = false
  for _, b in ipairs(t:activeButtons()) do if b == t.githubButton then found = true end end
  T.ok(found, "tra i tasti attivi")
  t.githubButton.onClick(); T.eq(opened, "https://github.com/matteocallegari26/bisca")
  love.system.openURL = old
end)
T.it("l'icona è originale: 10x10 pixel logici, disegnata dal codice", function()
  local img = require("src.gfx.github_art").icon()
  T.eq({img:getWidth(), img:getHeight()}, {10 * 4, 10 * 4})
end)
end)
T.describe("titolo su telefono", function()
T.it("su iPhone il titolo non ha Esci; su Android e PC sì", function()
  local Platform = require("src.platform")
  local function quitVisible()
    local t = setmetatable({}, {__index = Title}); t:enter()
    for _, b in ipairs(t.buttons) do if b.tkey == "title.quit" then return b.visible ~= false end end
    return false
  end
  Platform.force("iOS"); T.ok(not quitVisible())
  Platform.force("Android"); T.ok(quitVisible())
  Platform.force(nil); T.ok(quitVisible())
end)
end)

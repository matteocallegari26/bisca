-- Avviso di aggiornamento: Aggiorna, Dopo, Salta.
local T = require("tests.runner"); local Update = require("src.net.update"); local Latest = require("src.net.latest")
local Settings = require("src.settings"); local Save = require("src.save"); local Scenes = require("src.ui.scenes")
local I18n = require("src.i18n"); local W = require("src.ui.widgets")
T.describe("avviso di aggiornamento", function()
T.it("si mostra solo per una versione più nuova e non saltata", function()
  T.ok(Update.shouldShow("1.5", "1.4", nil)); T.ok(not Update.shouldShow("1.4", "1.4", nil))
  T.ok(not Update.shouldShow("1.3", "1.4", nil)); T.ok(not Update.shouldShow(nil, "1.4", nil))
  T.ok(not Update.shouldShow("1.5", "1.4", "1.5")); T.ok(Update.shouldShow("1.6", "1.4", "1.5"))
end)
T.it("Salta ricorda la versione, Dopo no, Aggiorna apre la pagina della release", function()
  Save.prefix = "test-"; Settings.values.skipVersion = nil
  local opened, pops = nil, 0
  local oldOpen, oldPop = love.system.openURL, Scenes.pop
  love.system.openURL = function(u) opened = u end; Scenes.pop = function() pops = pops + 1 end
  local U = require("src.ui.update")
  local s = setmetatable({}, {__index = U}); s:enter({version = "1.5"})
  T.eq(#s.buttons, 3); T.eq(s.buttons[1].tkey, "update.update"); T.eq(s.buttons[2].tkey, "update.later"); T.eq(s.buttons[3].tkey, "update.skip")
  s.buttons[2].onClick(); T.eq(Settings.get("skipVersion"), nil); T.eq(pops, 1); T.eq(opened, nil)
  s.buttons[1].onClick(); T.eq(opened, Latest.URL); T.eq(Settings.get("skipVersion"), nil); T.eq(pops, 2)
  s.buttons[3].onClick(); T.eq(Settings.get("skipVersion"), "1.5"); T.eq(pops, 3)
  s:key("escape"); T.eq(pops, 4); T.eq(Settings.get("skipVersion"), "1.5")
  love.system.openURL, Scenes.pop = oldOpen, oldPop
  Settings.values.skipVersion = nil; Save.remove("settings"); Save.prefix = ""
end)
T.it("una versione saltata non valida non si salva", function()
  Settings.values.skipVersion = nil; Save.prefix = "test-"
  Settings.set("skipVersion", "abc"); T.eq(Settings.get("skipVersion"), nil)
  Settings.set("skipVersion", "1.10.2"); T.eq(Settings.get("skipVersion"), "1.10.2")
  Settings.values.skipVersion = nil; Save.remove("settings"); Save.prefix = ""
end)
T.it("GitHub non risponde: niente pannello e il titolo resta usabile", function()
  local pushed = {}; local oldPush = Scenes.push
  Scenes.push = function(name, p) pushed[#pushed + 1] = {name, p} end
  local Title = require("src.ui.title"); local t = setmetatable({}, {__index = Title}); t:enter()
  local oldState, oldVersion, oldShown = Latest.state, Latest.version, G.updateShown
  G.updateShown = nil
  Latest.state, Latest.version = "unknown", nil; t:update(0.1); T.eq(#pushed, 0)
  Latest.state, Latest.version = "old", "99.0"; t:update(0.1); T.eq(#pushed, 1); T.eq(pushed[1][1], "update"); T.eq(pushed[1][2].version, "99.0")
  t:update(0.1); T.eq(#pushed, 1)   -- una volta sola per avvio
  Scenes.push = oldPush; Latest.state, Latest.version, G.updateShown = oldState, oldVersion, oldShown
end)
T.it("i testi dell'avviso ci sono in tutte le lingue", function()
  for _, l in ipairs(I18n.LANGS) do
    for _, k in ipairs({"update.title", "update.versions", "update.update", "update.later", "update.skip"}) do T.ok(I18n.strings(l)[k], l .. " " .. k) end
  end
end)
end)

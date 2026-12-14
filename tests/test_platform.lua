-- Piattaforma: Windows, Android, iPhone; sul PC si può simulare un telefono.
local T = require("tests.runner"); local Platform = require("src.platform")
T.describe("piattaforma", function()
T.it("forzata Android è un telefono; senza forzare, su questo PC no", function()
  Platform.force("Android"); T.eq(Platform.os(), "Android"); T.ok(Platform.mobile())
  Platform.force("iOS"); T.eq(Platform.os(), "iOS"); T.ok(Platform.mobile())
  Platform.force(nil); T.eq(Platform.os(), love.system.getOS()); T.ok(not Platform.mobile())
end)
-- con una finestra ridimensionabile SDL segue il sensore e il gioco si gira in verticale
T.it("sul telefono la finestra di conf.lua non si ridimensiona, sul PC sì", function()
  local function conf(os)
    local env = setmetatable({love = {_os = os}, arg = {}, require = function(m)
      if m:match("^src%.gfx%.") then return {enable = function() end} end
      return require(m)
    end}, {__index = _G})
    local f = assert(love.filesystem.load("conf.lua")); setfenv(f, env); f()
    local t = {window = {}, modules = {}}; env.love.conf(t)
    return t.window
  end
  T.eq(conf("Android").resizable, false); T.eq(conf("iOS").resizable, false)
  T.eq(conf("Windows").resizable, true)
end)
end)

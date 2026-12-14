-- Piattaforma: Windows, Android, iPhone; sul PC si può simulare un telefono.
local T = require("tests.runner"); local Platform = require("src.platform")
T.describe("piattaforma", function()
T.it("forzata Android è un telefono; senza forzare, su questo PC no", function()
  Platform.force("Android"); T.eq(Platform.os(), "Android"); T.ok(Platform.mobile())
  Platform.force("iOS"); T.eq(Platform.os(), "iOS"); T.ok(Platform.mobile())
  Platform.force(nil); T.eq(Platform.os(), love.system.getOS()); T.ok(not Platform.mobile())
end)
end)

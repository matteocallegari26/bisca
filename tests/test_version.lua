local T = require("tests.runner")
local function text(p) return (assert(love.filesystem.read(p), p):gsub("\r", "")) end
T.describe("versione", function()
T.it("il registro delle novità comincia dalla versione del gioco e ogni versione dice cosa è aggiunto, modificato e tolto", function()
  local log = text("CHANGELOG.md"); local n
  local first = log:match("\n## (%d[%d%.]*)"); T.eq(first, require("src.version"))
  n = 0
  for block in (log:gsub("\n## ", "\0")):gmatch("%z([^%z]+)") do n = n + 1
    local at = 0
    for _, h in ipairs({"### Aggiunto", "### Modificato", "### Tolto"}) do local p = block:find("\n" .. h .. "\n", 1, true); T.ok(p and p > at, h .. " in " .. block:sub(1, 12)); at = p end
  end
  T.ok(n >= 2, n)
end)
T.it("build.ps1 va anche su GitHub: cartella di LÖVE, smoke a scelta, icone dei telefoni senza finestra", function()
  local b = text("build.ps1")
  T.ok(b:find("LoveDir", 1, true)); T.ok(b:find("SkipSmoke", 1, true)); T.ok(b:find("--make-icons", 1, true))
  T.ok(text("conf.lua"):find('hasArg("--make-icons")', 1, true))
end)
T.it("installer e zip prendono la versione dal gioco", function()
  T.ok(text("installer/bisca.iss"):find("#ifndef MyVersion", 1, true)); local b = text("build.ps1")
  T.ok(b:find("version.lua", 1, true)); T.ok(b:find("/DMyVersion=", 1, true)); T.ok(not b:find("Bisca-%d")); T.ok(not text("src/ui/title.lua"):find('"v%d'))
end)
end)

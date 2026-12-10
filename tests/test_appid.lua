-- L'identità con cui Windows mette il gioco nella barra delle applicazioni.
local T = require("tests.runner"); local AppId = require("src.gfx.appid")
T.describe("identità nella barra di Windows", function()
T.it("il gioco si presenta come Bisca e non come il motore", function()
  if jit.os ~= "Windows" then return end
  T.eq(AppId.current(), AppId.ID)       -- l'ha impostata conf.lua all'avvio
end)
T.it("i collegamenti dell'installer hanno la stessa identità del gioco", function()
  local f = assert(io.open("installer/bisca.iss", "rb")); local s = f:read("*a"); f:close(); local n = 0
  for line in s:gmatch("[^\r\n]+") do
    if line:find('^Name: "{auto') then n = n + 1; T.ok(line:find('AppUserModelID: "' .. AppId.ID .. '"', 1, true), line) end
  end
  T.eq(n, 2)
end)
end)

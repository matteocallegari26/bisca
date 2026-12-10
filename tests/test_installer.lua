local T = require("tests.runner")
local function iss() return (love.filesystem.read("installer/bisca.iss"):gsub("\r", "")) end
-- righe vere di una sezione (senza commenti)
local function section(name)
  local out, on = {}, false
  for line in iss():gmatch("[^\n]+") do
    local s = line:match("^%[(%a+)%]")
    if s then on = s == name elseif on and not line:match("^%s*;") then out[#out + 1] = line end
  end
  return out
end
T.describe("installer", function()
T.it("per tutti gli utenti installa in Program Files a 64 bit, solo su Windows a 64 bit", function()
  local s = iss()
  T.ok(s:find("\nArchitecturesAllowed=x64compatible", 1, true) ~= nil)
  T.ok(s:find("\nArchitecturesInstallIn64BitMode=x64compatible", 1, true) ~= nil)
end)
T.it("aggiorna l'installazione che trova: stesso AppId, stessa cartella, gioco chiuso", function()
  local s = iss()
  -- l'AppId è quello della prima 1.0: se cambia, Windows vede due programmi
  T.ok(s:find("\nAppId={{8F3C2A6E-5B1D-4E7A-9C42-B1D5A7E3F902}\n", 1, true) ~= nil)
  for _, l in ipairs({"UsePreviousAppDir=yes", "UsePreviousTasks=yes", "UsePreviousPrivileges=yes", "DisableDirPage=auto",
                      "CloseApplications=yes", "RestartApplications=no"}) do T.ok(s:find("\n" .. l .. "\n", 1, true) ~= nil, l) end
  T.ok(s:find("function IsUpdate", 1, true) ~= nil); T.ok(s:find("wpSelectTasks", 1, true) ~= nil)
end)
T.it("non scrive né cancella niente nella cartella dei salvataggi", function()
  T.eq(#section("UninstallDelete"), 0); T.eq(#section("InstallDelete"), 0)
  for _, name in ipairs({"Files", "Dirs", "Run", "UninstallRun", "Code"}) do
    for _, l in ipairs(section(name)) do T.ok(not l:lower():find("userappdata", 1, true), l); T.ok(not l:find("DelTree", 1, true), l) end
  end
end)
T.it("i salvataggi stanno nella cartella dati dell'utente, non accanto al gioco", function()
  local t = {window = {}, modules = {}}
  local old = love.conf; love.filesystem.load("conf.lua")(); love.conf(t); love.conf = old
  T.eq(t.identity, "Bisca"); T.eq(t.appendidentity, false)
end)
end)

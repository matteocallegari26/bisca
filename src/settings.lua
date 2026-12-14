-- Opzioni del giocatore, salvate su disco.
local Save = require("src.save")
local I18n = require("src.i18n")

local Settings = {}

Settings.defaults = {speed = 1, volume = 0.7, crt = "pieno", fullscreen = false}

local valid = {
  speed = function(v) return v == 1 or v == 2 or v == 4 end,
  volume = function(v) return type(v) == "number" and v >= 0 and v <= 1 end,
  crt = function(v) return v == "spento" or v == "leggero" or v == "pieno" end,
  fullscreen = function(v) return type(v) == "boolean" end,
  -- nessuna lingua salvata = primo avvio: il gioco la chiede
  lang = function(v) return I18n.valid(v) end,
  -- multigiocatore: nome, rete locale o internet, indirizzo del server
  name = function(v) return type(v) == "string" and #v <= 48 end,
  netMode = function(v) return v == "lan" or v == "net" end,
  server = function(v) return type(v) == "string" and #v <= 80 end,
  -- avviso di aggiornamento: la versione per cui si è premuto "Salta"
  skipVersion = function(v) return type(v) == "string" and #v <= 16 and v:match("^%d[%d%.]*$") ~= nil end,
}

Settings.values = {}
for k, v in pairs(Settings.defaults) do Settings.values[k] = v end

function Settings.load()
  local t = Save.read("settings")
  if type(t) == "table" then
    for k, check in pairs(valid) do
      if t[k] ~= nil and check(t[k]) then Settings.values[k] = t[k] end
    end
  end
end

function Settings.save()
  Save.write("settings", Settings.values)
end

function Settings.get(k)
  return Settings.values[k]
end

function Settings.set(k, v)
  if valid[k] and valid[k](v) then
    Settings.values[k] = v
    Settings.save()
  end
end

return Settings

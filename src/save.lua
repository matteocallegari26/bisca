-- Lettura e scrittura dei salvataggi con love.filesystem (cartella dati utente).
-- Save.prefix separa i salvataggi del tour di debug da quelli veri.
local Serialize = require("src.core.serialize")

local Save = {prefix = ""}

local function path(name) return Save.prefix .. name end

function Save.read(name)
  local ok, res = pcall(function()
    if not love.filesystem.getInfo(path(name)) then return nil end
    local data = love.filesystem.read(path(name))
    return Serialize.decode(data)
  end)
  if ok then return res end
  return nil
end

function Save.write(name, tbl)
  local ok, res = pcall(love.filesystem.write, path(name), Serialize.encode(tbl))
  return ok and res == true
end

-- Il file così com'è, senza decodificarlo (trasferimento dei dati).
function Save.readText(name)
  local ok, res = pcall(function()
    if not love.filesystem.getInfo(path(name)) then return nil end
    return love.filesystem.read(path(name))
  end)
  return ok and res or nil
end

function Save.writeText(name, s)
  local ok, res = pcall(love.filesystem.write, path(name), s)
  return ok and res == true
end

function Save.remove(name)
  pcall(love.filesystem.remove, path(name))
end

return Save

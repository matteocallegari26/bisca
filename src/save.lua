-- Lettura e scrittura dei salvataggi con love.filesystem (cartella dati utente).
local Serialize = require("src.core.serialize")

local Save = {}

function Save.read(name)
  local ok, res = pcall(function()
    if not love.filesystem.getInfo(name) then return nil end
    local data = love.filesystem.read(name)
    return Serialize.decode(data)
  end)
  if ok then return res end
  return nil
end

function Save.write(name, tbl)
  local ok, res = pcall(love.filesystem.write, name, Serialize.encode(tbl))
  return ok and res == true
end

function Save.remove(name)
  pcall(love.filesystem.remove, name)
end

return Save

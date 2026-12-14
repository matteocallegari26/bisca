-- Pacchetto dei salvataggi da spostare su un altro dispositivo: la partita in
-- corso e il record, come testo. Chi riceve controlla, salva e rilegge; chi
-- invia cancella solo dopo l'OK (vedi src/net/transfer.lua).
local Save = require("src.save")
local Serialize = require("src.core.serialize")
local Record = require("src.core.record")

local Bundle = {}

function Bundle.collect()
  return {run = Save.readText("run"), record = Save.readText("record")}
end

-- Impronta del pacchetto: chi riceve la rimanda nell'OK.
function Bundle.sum(b)
  local raw = love.data.hash("md5", (b.run or "") .. "\0" .. (b.record or ""))
  return love.data.encode("string", "hex", raw)
end

local function decode(text)
  if type(text) ~= "string" then return nil end
  local ok, t = pcall(Serialize.decode, text)
  return ok and type(t) == "table" and t or nil
end

function Bundle.check(b)
  if type(b) ~= "table" then return false, "transfer.bad" end
  if b.run ~= nil then
    local t = decode(b.run)
    local Run = require("src.core.run")
    if not t or Run.deserialize(t.run or t) == nil then return false, "transfer.bad" end
  end
  if b.record ~= nil and not decode(b.record) then return false, "transfer.bad" end
  return true
end

function Bundle.mergeRecord(a, b)
  a, b = Record.sanitize(a), Record.sanitize(b)
  return {bestScore = math.max(a.bestScore, b.bestScore), bestGiro = math.max(a.bestGiro, b.bestGiro),
          runs = a.runs + b.runs, sorsi = a.sorsi + b.sorsi}
end

-- Salva quello che è arrivato: la partita (se c'è) prende il posto di quella
-- di qui, il record si unisce. Vero solo se la partita riletta è identica.
function Bundle.apply(b)
  if not Bundle.check(b) then return false end
  if b.run then
    if not Save.writeText("run", b.run) or Save.readText("run") ~= b.run then return false end
  end
  if b.record then
    if not Save.write("record", Bundle.mergeRecord(Save.read("record"), decode(b.record))) then return false end
  end
  return true
end

function Bundle.clear()
  Save.remove("run")
  Save.remove("record")
end

return Bundle

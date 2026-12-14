-- Codice del trasferimento: 8 cifre (es. "4821 0937"). Dentro ci sono le
-- ultime due parti dell'indirizzo di chi invia (le prime due sono quelle di
-- chi riceve: stessa rete di casa), quale porta usa e un numero a caso.
local Ports = require("src.net.ports")

local Code = {}

local MAX = (65535 * 10 + 9) * 150 + 149   -- 98.303.999

local function parts(ip)
  if type(ip) ~= "string" then return nil end
  local a, b, c, d = ip:match("^(%d+)%.(%d+)%.(%d+)%.(%d+)$")
  if not a then return nil end
  a, b, c, d = tonumber(a), tonumber(b), tonumber(c), tonumber(d)
  if a > 255 or b > 255 or c > 255 or d > 255 then return nil end
  return a, b, c, d
end

function Code.make(ip, offset, nonce)
  local _, _, c, d = parts(ip)
  local v = ((c * 256 + d) * 10 + offset) * 150 + nonce
  return ("%08d"):format(v)
end

function Code.read(code, myIp)
  if type(code) ~= "string" or not code:match("^%d%d%d%d%d%d%d%d$") then return nil end
  local a, b = parts(myIp)
  if not a then return nil end
  local v = tonumber(code)
  if v > MAX then return nil end
  local nonce = v % 150; v = (v - nonce) / 150
  local offset = v % 10; v = (v - offset) / 10
  local d = v % 256; local c = (v - d) / 256
  return {ip = ("%d.%d.%d.%d"):format(a, b, c, d), port = Ports.transfer + offset, nonce = nonce}
end

function Code.clean(text)
  return (tostring(text or ""):gsub("%D", "")):sub(1, 8)
end

function Code.format(code)
  return code:sub(1, 4) .. " " .. code:sub(5, 8)
end

return Code

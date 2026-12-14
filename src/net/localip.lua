-- Indirizzo di questo dispositivo nella rete di casa (192.168.x.x, 10.x.x.x,
-- 172.16-31.x.x). Serve al codice del trasferimento.
local LocalIP = {}

local function private(ip)
  local a, b = ip:match("^(%d+)%.(%d+)%.%d+%.%d+$")
  a, b = tonumber(a), tonumber(b)
  if not a then return false end
  return a == 10 or (a == 192 and b == 168) or (a == 172 and b >= 16 and b <= 31)
end

function LocalIP.pick(list)
  for _, ip in ipairs(list or {}) do
    if type(ip) == "string" and private(ip) then return ip end
  end
  return nil
end

function LocalIP.get()
  local ok, socket = pcall(require, "socket")
  if not ok then return nil end
  -- un socket UDP "puntato" fuori non manda niente, ma dice da quale indirizzo uscirebbe
  local found
  pcall(function()
    local u = socket.udp()
    u:setpeername("8.8.8.8", 53)
    found = LocalIP.pick({(u:getsockname())})
    u:close()
  end)
  if found then return found end
  pcall(function()
    local _, info = socket.dns.toip(socket.dns.gethostname())
    found = LocalIP.pick(info and info.ip)
  end)
  return found
end

return LocalIP

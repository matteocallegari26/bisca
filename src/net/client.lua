-- Collegamento a un server delle stanze. update() restituisce i messaggi
-- arrivati; state: "connecting", "ready", "closed".
local enet = require("enet")
local Codec = require("src.net.codec")
local Rooms = require("src.net.rooms")

local Client = {}
Client.__index = Client

-- address: "indirizzo:porta". nil se non si può nemmeno provare.
function Client.new(address, opts)
  local c = setmetatable({state = "connecting", t = 0, name = opts.name, key = opts.key, timeout = opts.timeout or 6}, Client)
  c.host = enet.host_create(nil, 1, 1)
  local ok, peer = pcall(function() return c.host:connect(address, 1) end)
  if not ok or not peer then
    c.host:destroy()
    return nil
  end
  c.peer = peer
  return c
end

function Client:send(msg)
  if self.state ~= "closed" then self.peer:send(Codec.encode(msg), 0, "reliable") end
end

function Client:update(dt)
  local out = {}
  if self.state == "closed" then return out end
  local ok, ev = pcall(self.host.service, self.host, 0)
  while ok and ev do
    if ev.type == "connect" then
      if self.key then self.peer:timeout(64, 120000, 180000) else self.peer:timeout(32, 6000, 15000) end
      self:send({t = "hello", v = Rooms.VERSION, name = self.name, key = self.key})
    elseif ev.type == "receive" then
      local m = Codec.decode(ev.data)
      if m and m.t == "welcome" then self.state, self.id = "ready", m.id end
      if m then out[#out + 1] = m end
    elseif ev.type == "disconnect" then
      self.state = "closed"
      break
    end
    ok, ev = pcall(self.host.service, self.host, 0)
  end
  if self.state == "connecting" then
    self.t = self.t + dt
    if self.t > self.timeout then self.state = "closed" end
  end
  return out
end

-- Saluta e chiude. Le ultime cose mandate partono comunque.
function Client:close()
  if self.host then
    if self.state ~= "closed" then
      self.peer:disconnect_later()
      local t0 = love.timer.getTime()
      while love.timer.getTime() - t0 < 0.15 do
        local ok, ev = pcall(self.host.service, self.host, 5)
        if not ok or (ev and ev.type == "disconnect") then break end
      end
    end
    self.host:destroy()
    self.host, self.state = nil, "closed"
  end
end

return Client

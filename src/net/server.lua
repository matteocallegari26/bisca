-- Server delle stanze su enet. Lo stesso codice serve in due casi:
--   rete locale: dentro il gioco di chi ospita (opts.key riconosce chi ospita);
--   internet:    da solo, con "Bisca.exe --server [porta]".
local enet = require("enet")
local socket = require("socket")
local Codec = require("src.net.codec")
local Rooms = require("src.net.rooms")
local Ports = require("src.net.ports")

local Server = {}
Server.__index = Server

local MAX_PER_SECOND = 60      -- messaggi; oltre, si stacca
local MAX_IN = 2048            -- byte di un messaggio in arrivo
local MAX_SAME_IP = 32         -- collegamenti dallo stesso indirizzo

-- opts: port, search (porta della ricerca locale, nil = spenta), key, peers.
function Server.new(opts)
  local s = setmetatable({ids = {}, links = {}, perIp = {}, nextId = 1}, Server)
  local tries = opts.exact and 1 or Ports.tries
  for i = 0, tries - 1 do
    local ok, h = pcall(enet.host_create, "*:" .. (opts.port + i), opts.peers or 64, 1)
    if ok and h then s.host, s.port = h, opts.port + i; break end
  end
  if not s.host then error("nessuna porta libera da " .. opts.port) end
  if opts.search then
    local u = socket.udp4()
    u:settimeout(0)
    for i = 0, Ports.tries - 1 do
      if u:setsockname("*", opts.search + i) then s.udp = u; break end
    end
    if not s.udp then u:close() end
  end
  s.key = opts.key
  s.rooms = Rooms.new{
    rng = love.math.newRandomGenerator(os.time() + math.floor(love.timer.getTime() * 1e6) % 1e6),
    send = function(id, msg) s:send(id, msg) end,
    owner = opts.key and -1 or nil,   -- finché chi ospita non si presenta non crea nessuno
  }
  s.last = love.timer.getTime()
  return s
end

function Server:send(id, msg)
  local l = self.links[id]
  if l then l.peer:send(Codec.encode(msg), 0, "reliable") end
end

local function drop(self, id)
  local l = self.links[id]
  self.ids[l.peer:index()] = nil
  self.perIp[l.ip] = self.perIp[l.ip] > 1 and self.perIp[l.ip] - 1 or nil
  self.links[id] = nil
  self.rooms:disconnect(id)
end

function Server:receive(id, data)
  local l = self.links[id]
  l.count = l.count + 1
  if l.count > MAX_PER_SECOND then
    l.peer:disconnect()
    return drop(self, id)
  end
  local msg = #data <= MAX_IN and Codec.decode(data)
  if not msg then return end
  if self.key and msg.t == "hello" and msg.key == self.key then
    self.rooms.owner = id
    -- chi ospita può tenere ferma la finestra a lungo (la trascina, il PC
    -- rallenta): non per questo la stanza chiude a tutti
    l.peer:timeout(64, 120000, 180000)
  end
  self.rooms:handle(id, msg)
end

-- Risponde a chi cerca stanze in rete locale.
function Server:answerSearches()
  if not self.udp then return end
  for _ = 1, 20 do
    local data, ip, port = self.udp:receivefrom()
    if not data and ip == "timeout" then return end
    local q = data and Codec.decode(data)
    if q and q.q == "bisca?" and q.v == Rooms.VERSION then
      local rooms
      if q.code ~= nil then
        local code = Rooms.cleanCode(q.code)
        rooms = code and self.rooms.byCode[code] and {{code = code}}
      else
        rooms = self.rooms:list()
        if #rooms == 0 then rooms = nil end
      end
      if rooms then self.udp:sendto(Codec.encode{q = "bisca!", port = self.port, rooms = rooms, n = q.n}, ip, port) end
    end
  end
end

-- Un passo: aspetta al massimo ms millesimi, poi gestisce tutto quel che c'è.
function Server:step(ms)
  local ev = self.host:service(ms or 0)
  while ev do
    local idx = ev.peer:index()
    if ev.type == "connect" then
      local ip = tostring(ev.peer):match("^(.*):%d+$") or "?"
      if (self.perIp[ip] or 0) >= MAX_SAME_IP then
        ev.peer:disconnect()
      else
        local id = self.nextId
        self.nextId = id + 1
        self.ids[idx] = id
        self.perIp[ip] = (self.perIp[ip] or 0) + 1
        self.links[id] = {peer = ev.peer, ip = ip, count = 0}
        ev.peer:timeout(32, 6000, 15000)
        self.rooms:connect(id, ip)
      end
    elseif self.ids[idx] then
      if ev.type == "receive" then self:receive(self.ids[idx], ev.data) else drop(self, self.ids[idx]) end
    end
    ev = self.host:service(0)
  end
  self:answerSearches()
  local now = love.timer.getTime()
  self.rooms:update(now - self.last)
  self.last = now
  self.sec = self.sec or now
  if now - self.sec >= 1 then
    self.sec = now
    for _, l in pairs(self.links) do l.count = 0 end
  end
end

-- Chiude avvisando tutti.
function Server:close()
  for id, l in pairs(self.links) do
    if self.rooms.peers[id].room then self:send(id, {t = "left", key = "net.hostLeft"}) end
    l.peer:disconnect_later()
  end
  local t0 = love.timer.getTime()
  while next(self.links) and love.timer.getTime() - t0 < 0.4 do
    local ev = self.host:service(10)
    if ev and ev.type == "disconnect" then
      local id = self.ids[ev.peer:index()]
      if id then self.links[id] = nil end
    end
  end
  self.host:flush()
  self.host:destroy()
  if self.udp then self.udp:close() end
end

return Server

-- Sessione multigiocatore usata dalle schermate. Nasconde la differenza tra
-- rete locale (si cercano le stanze con un avviso, chi ospita fa da server) e
-- internet (un server unico tiene l'elenco).
--
-- Da leggere: rooms (elenco), room (stanza in cui si è), me, busy, error e
-- left (chiavi dei testi), takeEvents() (eventi della partita).
local socket = require("socket")
local Codec = require("src.net.codec")
local Rooms = require("src.net.rooms")
local Client = require("src.net.client")
local Ports = require("src.net.ports")

local Online = {}
Online.__index = Online

local SEARCH_EVERY, FORGET = 1.0, 3.2   -- secondi: nuova ricerca, stanza non più vista
local CODE_WAIT = 2.5                   -- quanto si cerca un codice in rete locale
local LIST_EVERY = 2.0

function Online.new(opts)
  return setmetatable({name = opts.name, mode = opts.mode or "lan", server = opts.server or Ports.server,
    ports = opts.ports or Ports, rooms = {}, found = {}, events = {}, t = 0, connectTimeout = 6}, Online)
end

-- Indirizzo "host" o "host:porta" scritto a mano; nil se non ha senso.
function Online.cleanAddress(s)
  s = (s or ""):gsub("%s", "")
  local host, port = s:match("^([%w%.%-]+):?(%d*)$")
  port = port ~= "" and tonumber(port) or Ports.port
  if not host or not port or port < 1 or port > 65535 then return nil end
  return host .. ":" .. port
end

-- Quel che arriva da altri PC si ripulisce: una riga dell'elenco…
local function cleanEntry(r)
  if type(r) ~= "table" or type(r.n) ~= "number" or type(r.name) ~= "string" then return nil end
  local code = Rooms.cleanCode(r.code)
  return code and {code = code, name = Rooms.cleanName(r.name), n = r.n, max = Rooms.MAX, state = r.state == "game" and "game" or "lobby"}
end

-- … e una stanza. nil se manca qualcosa.
local function cleanRoom(m)
  if type(m.members) ~= "table" or not Rooms.cleanCode(m.code) then return nil end
  local members = {}
  for i, p in ipairs(m.members) do
    local a = type(p) == "table" and p.avatar
    if i > Rooms.MAX or type(a) ~= "number" or a < 1 or a > Rooms.MAX or a % 1 ~= 0 or type(p.id) ~= "number" then return nil end
    members[i] = {id = p.id, name = Rooms.cleanName(p.name), avatar = a}
  end
  return {code = Rooms.cleanCode(m.code), public = m.public == true, host = m.host, state = m.state == "game" and "game" or "lobby",
    members = members, max = Rooms.MAX}
end

function Online:isHost() return self.room ~= nil and self.room.host == self.me end

-- Dati di un giocatore della stanza.
function Online:member(id)
  for _, m in ipairs(self.room and self.room.members or {}) do if m.id == id then return m end end
end

---------------------------------------------------------------- apertura e chiusura

function Online:open()
  self.error, self.left = nil, nil
  if self.mode == "lan" then
    self.nextSearch = 0
    self:openSockets()
  else
    self:connectInternet()
  end
end

-- Un socket per ogni scheda di rete: Windows manda l'avviso a tutti da una
-- scheda sola (spesso una virtuale), così invece parte da ognuna.
function Online:openSockets()
  self.socks = {}
  local function add(ip, targets)
    local u = socket.udp4()
    u:settimeout(0)
    if u:setsockname(ip, 0) and u:setoption("broadcast", true) then
      self.socks[#self.socks + 1] = {udp = u, targets = targets}
    else
      u:close()
    end
  end
  add("*", {"255.255.255.255", "127.0.0.1"})
  pcall(function()
    local _, info = socket.dns.toip(socket.dns.gethostname())
    for i, ip in ipairs(info and info.ip or {}) do
      local net = ip:match("^(%d+%.%d+%.%d+)%.%d+$")
      if net and i <= 8 then add(ip, {"255.255.255.255", net .. ".255"}) end
    end
  end)
end

function Online:fail(key)
  self.error, self.busy, self.want = key, nil, nil
end

function Online:connectInternet()
  local addr = Online.cleanAddress(self.server)
  self.client = addr and Client.new(addr, {name = self.name, timeout = self.connectTimeout})
  self.nextList = 0
  if not self.client then return self:fail("net.badAddress") end
  self.linking, self.leaving = true, nil
end

local function stopServer(self)
  if not self.thread then return end
  self.toServer:push("stop")
  self.fromServer:demand(0.8)
  self.thread = nil
end

local function dropClient(self)
  if self.client then self.client:close(); self.client = nil end
end

function Online:close()
  dropClient(self)
  stopServer(self)
  for _, k in ipairs(self.socks or {}) do k.udp:close() end
  self.socks = nil
  self.room, self.busy, self.want, self.rooms, self.found, self.events = nil, nil, nil, {}, {}, {}
end

function Online:setMode(mode)
  self:close()
  self.mode = mode
  self:open()
end

---------------------------------------------------------------- azioni

function Online:send(msg) if self.client then self.client:send(msg) end end

function Online:create(public)
  if self.busy or self.room then return end
  self.error, self.left, self.busy = nil, nil, "create"
  self.want = {t = "create", public = public}
  if self.mode == "net" then return self:needClient() end
  local key = string.format("%d-%d", love.math.random(2 ^ 30), love.math.random(2 ^ 30))
  self.toServer, self.fromServer = love.thread.newChannel(), love.thread.newChannel()
  self.thread = love.thread.newThread("src/net/server_thread.lua")
  self.thread:start({port = self.ports.port, search = self.ports.search, key = key}, self.toServer, self.fromServer)
  self.hostKey = key
end

-- Entra in una stanza dell'elenco, o con un codice scritto a mano.
function Online:join(target)
  if self.busy or self.room then return end
  self.error, self.left = nil, nil
  local entry = type(target) == "table" and target or nil
  local code = Rooms.cleanCode(entry and entry.code or target)
  if not code then return self:fail("net.badCode") end
  self.busy, self.want = "join", {t = "join", code = code}
  if self.mode == "net" then return self:needClient() end
  if entry and entry.address then return self:link(entry.address) end
  self.codeUntil, self.nextSearch = self.t + CODE_WAIT, 0
end

-- In internet: se il collegamento non c'è (più), lo rifà.
function Online:needClient()
  if not self.client or self.client.state == "closed" then
    dropClient(self)
    self:connectInternet()
  elseif self.client.state == "ready" then
    -- il nome può essere cambiato dopo il collegamento
    self:send{t = "hello", v = Rooms.VERSION, name = self.name}
    self:send(self.want)
    self.want = nil
  end
end

function Online:link(address)
  self.codeUntil = nil
  dropClient(self)
  self.client = Client.new(address, {name = self.name, key = self.hostKey, timeout = self.connectTimeout})
  if not self.client then self:fail("net.noAnswer") end
end

function Online:setPublic(v) self:send{t = "visibility", public = v} end
function Online:start() self.error = nil; self:send{t = "start"} end
function Online:kick(id) self:send{t = "kick", id = id} end

function Online:leave()
  if not self.room then return end
  self:send{t = "leave"}
  self.room, self.events = nil, {}
  self.leaving = self.mode == "net"
  if self.mode == "lan" then
    dropClient(self)
    stopServer(self)
    self.hostKey = nil
  end
  self.found, self.rooms = {}, {}
  self.nextList, self.nextSearch = 0, 0
end

function Online:takeEvents()
  local e = self.events
  self.events = {}
  return e
end

---------------------------------------------------------------- ricerca in rete locale

function Online:search()
  local msg = {q = "bisca?", v = Rooms.VERSION}
  if self.codeUntil then msg.code = self.want.code end
  local data = Codec.encode(msg)
  for _, k in ipairs(self.socks) do
    for _, ip in ipairs(k.targets) do
      for i = 0, Ports.tries - 1 do k.udp:sendto(data, ip, self.ports.search + i) end
    end
  end
end

function Online:readAnswers(udp)
  for _ = 1, 100 do
    local data, ip = udp:receivefrom()
    if not data and ip == "timeout" then return end
    local m = data and Codec.decode(data)
    if m and m.q == "bisca!" and type(m.port) == "number" and type(m.rooms) == "table" then
      local address = ip .. ":" .. m.port
      for _, r in ipairs(m.rooms) do
        if self.codeUntil and type(r) == "table" and r.code == self.want.code then return self:link(address) end
        local e = cleanEntry(r)
        if e then
          e.address, e.seen = address, self.t
          self.found[e.code] = e      -- la stessa stanza risponde da più schede di rete: resta una
        end
      end
    end
  end
end

function Online:updateSearch()
  if not self.socks or self.room then return end
  if self.t >= self.nextSearch then
    self.nextSearch = self.t + (self.codeUntil and 0.4 or SEARCH_EVERY)
    self:search()
  end
  for _, k in ipairs(self.socks) do
    if not self.client then self:readAnswers(k.udp) end
  end
  local list = {}
  for code, r in pairs(self.found) do
    if self.t - r.seen > FORGET then self.found[code] = nil else list[#list + 1] = r end
  end
  table.sort(list, function(a, b) return a.code < b.code end)
  self.rooms = list
  if self.codeUntil and self.t > self.codeUntil then self.codeUntil = nil; self:fail("net.noRoom") end
end

---------------------------------------------------------------- messaggi

local M = {}
function M:welcome(m)
  self.me, self.linking = m.id, nil
  if self.want then self:send(self.want); self.want = nil end
end
function M:rooms(m)
  self.rooms = {}
  for _, r in ipairs(type(m.rooms) == "table" and m.rooms or {}) do self.rooms[#self.rooms + 1] = cleanEntry(r) end
end
function M:room(m)
  local room = cleanRoom(m)
  if self.leaving or not room then return end
  self.room, self.busy, self.error = room, nil, nil
end
function M:ev(m)
  if self.leaving then return end
  if type(m.list) ~= "table" then return end
  for _, e in ipairs(m.list) do self.events[#self.events + 1] = e end
  self.sawEvents = true
end
function M:left(m)
  if self.leaving then self.leaving = nil; return end
  self.room, self.left, self.events = nil, type(m.key) == "string" and m.key or "net.lost", {}
end
function M:error(m)
  self:fail(type(m.key) == "string" and m.key or "net.noServer")
  -- in rete locale il collegamento serviva solo a quella stanza
  if self.mode == "lan" and not self.room then self.dropSoon = true end
end

function Online:update(dt)
  self.t = self.t + dt
  if self.mode == "lan" then self:updateSearch() end
  -- il server di chi ospita è partito?
  if self.thread and self.busy == "create" and not self.client then
    local r = self.fromServer:pop()
    if r and r.port then self:link("127.0.0.1:" .. r.port) end
    if (r and r.error) or self.thread:getError() then self.thread = nil; self:fail("net.noHost") end
  end
  local c = self.client
  if not c then return end
  for _, m in ipairs(c:update(dt)) do
    local h = type(m.t) == "string" and M[m.t]
    if h then h(self, m) end
  end
  if self.dropSoon then
    self.dropSoon = nil
    dropClient(self)
  elseif self.left and self.mode == "lan" and not self.room then
    dropClient(self)
    self.found = {}
  elseif c.state == "closed" then
    dropClient(self)
    if self.room then
      self.room, self.events, self.left = nil, {}, "net.lost"
      stopServer(self)
    end
    if self.mode == "net" then self.linking = nil; self.rooms = {}; self:fail("net.noServer")
    elseif self.busy then self:fail("net.noAnswer") end
  elseif self.mode == "net" and c.state == "ready" and not self.room and self.t >= self.nextList then
    self.nextList = self.t + LIST_EVERY
    self:send{t = "list"}
  end
end

return Online

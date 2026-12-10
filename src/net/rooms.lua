-- Stanze del multigiocatore: elenco, codici, permessi e partita in corso.
-- Niente rete: riceve i messaggi con handle(id, msg) e risponde con
-- opts.send(id, msg). Chi chiama fa passare il tempo con update(dt).
--
-- Messaggi di chi gioca: hello, list, create, join, leave, visibility, start,
-- kick, predict, play, auto. Risposte: welcome, rooms, room, ev, left, error.
local Font = require("src.gfx.font")
local Match = require("src.net.match")

local Rooms = {}
Rooms.__index = Rooms

Rooms.VERSION = require("src.version")      -- si gioca insieme solo con la stessa versione
Rooms.MAX = 8
Rooms.MIN = 2
Rooms.NAME_MAX = 12
local LETTERS = "ABCDEFGHJKLMNPQRSTUVWXYZ"   -- senza I e O, che si confondono
local BAD_CODES, BAD_WAIT = 8, 60            -- codici sbagliati prima del blocco

local known = {}
for _, ch in ipairs(Font.chars()) do known[ch] = true end

-- Nome mostrabile: solo caratteri che il gioco sa disegnare, al massimo 12.
-- typing: lascia lo spazio finale, chi scrive sta per aggiungere altro.
function Rooms.cleanName(s, typing)
  local out = {}
  if type(s) == "string" and #s <= 200 then
    for _, ch in ipairs(Font.chars(s)) do
      if known[ch] and not (ch == " " and (#out == 0 or out[#out] == " ")) then out[#out + 1] = ch end
      if #out == Rooms.NAME_MAX then break end
    end
  end
  while not typing and out[#out] == " " do out[#out] = nil end
  return table.concat(out)
end

-- Codice scritto a mano: maiuscole, senza spazi. nil se non può essere valido.
function Rooms.cleanCode(s)
  if type(s) ~= "string" or #s > 20 then return nil end
  s = s:upper():gsub("[^A-Z]", "")
  return #s == 5 and s or nil
end

-- opts: rng, send(id, msg), owner (in rete locale: l'unico che può creare; se
-- esce, la stanza chiude), maxRooms.
function Rooms.new(opts)
  return setmetatable({rng = opts.rng, send = opts.send, owner = opts.owner, maxRooms = opts.maxRooms or 500,
    peers = {}, byCode = {}, count = 0, time = 0, guards = {}}, Rooms)
end

-- address (senza porta) serve a contare i codici sbagliati anche tra un
-- collegamento e l'altro.
function Rooms:connect(id, address)
  self.peers[id] = {address = address or id}
end

function Rooms:error(id, key) self.send(id, {t = "error", key = key}) end

local function broadcast(self, room, msg)
  for _, m in ipairs(room.members) do self.send(m.id, msg) end
end

function Rooms:roomMsg(room)
  local members = {}
  for i, m in ipairs(room.members) do members[i] = {id = m.id, name = m.name, avatar = m.avatar} end
  return {t = "room", code = room.code, public = room.public, host = room.host, state = room.state, members = members, max = Rooms.MAX}
end

-- Spedisce a ciascuno gli eventi della partita, senza le carte altrui.
function Rooms:sendEvents(room, evs)
  if #evs == 0 then return end
  for _, m in ipairs(room.members) do
    local list = {}
    for i, e in ipairs(evs) do list[i] = room.match:viewEvent(e, m.id) end
    self.send(m.id, {t = "ev", list = list})
  end
  if room.match.state == "over" then
    room.match, room.state = nil, "lobby"
    broadcast(self, room, self:roomMsg(room))
  end
end

---------------------------------------------------------------- entrare e uscire

local function freeAvatar(room)
  local used = {}
  for _, m in ipairs(room.members) do used[m.avatar] = true end
  for a = 1, Rooms.MAX do if not used[a] then return a end end
end

local function enter(self, id, room)
  local p = self.peers[id]
  room.members[#room.members + 1] = {id = id, name = p.name, avatar = freeAvatar(room)}
  p.room = room
  broadcast(self, room, self:roomMsg(room))
  if room.match then self.send(id, {t = "ev", list = {room.match:snapshot(id)}}) end
end

local function close(self, room, key)
  for _, m in ipairs(room.members) do
    self.peers[m.id].room = nil
    self.send(m.id, {t = "left", key = key})
  end
  self.byCode[room.code] = nil
  self.count = self.count - 1
end

function Rooms:leave(id)
  local p = self.peers[id]
  local room = p and p.room
  if not room then return end
  p.room = nil
  for i, m in ipairs(room.members) do
    if m.id == id then table.remove(room.members, i); break end
  end
  if #room.members == 0 then
    self.byCode[room.code] = nil
    self.count = self.count - 1
    return
  end
  if self.owner == id then return close(self, room, "net.hostLeft") end
  if room.host == id then room.host = room.members[1].id end
  local evs = room.match and room.match:drop(id)
  broadcast(self, room, self:roomMsg(room))
  if evs then self:sendEvents(room, evs) end
end

function Rooms:disconnect(id)
  self:leave(id)
  self.peers[id] = nil
end

local function newCode(self)
  while true do
    local s = ""
    for _ = 1, 5 do local i = self.rng:random(1, #LETTERS); s = s .. LETTERS:sub(i, i) end
    if not self.byCode[s] then return s end
  end
end

---------------------------------------------------------------- elenco

function Rooms:list()
  local out = {}
  for code, r in pairs(self.byCode) do
    if r.public then
      local name = ""
      for _, m in ipairs(r.members) do if m.id == r.host then name = m.name end end
      out[#out + 1] = {code = code, name = name, n = #r.members, max = Rooms.MAX, state = r.state}
    end
  end
  -- prima quelle in attesa, poi le più piene
  table.sort(out, function(a, b)
    if a.state ~= b.state then return a.state == "lobby" end
    if a.n ~= b.n then return a.n > b.n end
    return a.code < b.code
  end)
  while #out > 60 do out[#out] = nil end
  return out
end

---------------------------------------------------------------- messaggi

local H = {}

function H:hello(id, p, msg)
  if p.room then return end
  if msg.v ~= Rooms.VERSION then return self:error(id, "net.version") end
  local name = Rooms.cleanName(msg.name)
  p.name = name ~= "" and name or ("Ospite " .. self.rng:random(10, 99))
  self.send(id, {t = "welcome", id = id})
end

function H:list(id) self.send(id, {t = "rooms", rooms = self:list()}) end

function H:create(id, p, msg)
  if p.room then return end
  if (self.owner and self.owner ~= id) or self.count >= self.maxRooms then return self:error(id, "net.noCreate") end
  local room = {code = newCode(self), public = msg.public == true, host = id, members = {}, state = "lobby"}
  self.byCode[room.code] = room
  self.count = self.count + 1
  enter(self, id, room)
end

function H:join(id, p, msg)
  if p.room then return end
  local g = self.guards[p.address]
  if g and g.bad >= BAD_CODES then return self:error(id, "net.tooMany") end
  local code = Rooms.cleanCode(msg.code)
  local room = code and self.byCode[code]
  if not room then
    g = g or {bad = 0}
    g.bad, g.untilTime = g.bad + 1, self.time + BAD_WAIT
    self.guards[p.address] = g
    return self:error(id, g.bad >= BAD_CODES and "net.tooMany" or "net.noRoom")
  end
  if #room.members >= Rooms.MAX then return self:error(id, "net.full") end
  enter(self, id, room)
end

-- La conferma serve a chi esce: fino a lì ignora i messaggi già in viaggio.
function H:leave(id)
  self:leave(id)
  self.send(id, {t = "left"})
end

function H:visibility(id, p, msg)
  local r = p.room
  if not r or r.host ~= id or type(msg.public) ~= "boolean" then return end
  r.public = msg.public
  broadcast(self, r, self:roomMsg(r))
end

function H:kick(id, p, msg)
  local r = p.room
  if not r or r.host ~= id or msg.id == id then return end
  local q = self.peers[msg.id or false]
  if not q or q.room ~= r then return end
  self:leave(msg.id)
  self.send(msg.id, {t = "left", key = "net.kicked"})
end

function H:start(id, p)
  local r = p.room
  if not r or r.host ~= id or r.state ~= "lobby" then return end
  if #r.members < Rooms.MIN then return self:error(id, "net.needTwo") end
  local ids = {}
  for i, m in ipairs(r.members) do ids[i] = m.id end
  r.match, r.state = Match.new{players = ids, rng = self.rng}, "game"
  broadcast(self, r, self:roomMsg(r))
  self:sendEvents(r, r.match:start())
end

local function move(fn)
  return function(self, id, p, msg)
    local r = p.room
    local evs = r and r.match and fn(r.match, id, msg)
    if evs then self:sendEvents(r, evs) end
  end
end
H.predict = move(function(m, id, msg) return m:predict(id, msg.n) end)
H.play = move(function(m, id, msg) return m:play(id, type(msg.card) == "number" and msg.card or 0, msg.high) end)
H.auto = move(function(m, id) return m:auto(id) end)

function Rooms:handle(id, msg)
  local p = self.peers[id]
  local h = p and type(msg) == "table" and type(msg.t) == "string" and H[msg.t]
  if not h then return end
  -- prima di presentarsi si può solo salutare
  if not p.name and msg.t ~= "hello" then return end
  h(self, id, p, msg)
end

function Rooms:update(dt)
  self.time = self.time + dt
  for a, g in pairs(self.guards) do
    if self.time > g.untilTime then self.guards[a] = nil end
  end
  for _, r in pairs(self.byCode) do
    if r.match then self:sendEvents(r, r.match:update(dt)) end
  end
end

return Rooms

-- Stanza finta, tutta in questo processo: serve al tour degli screenshot e ai
-- test delle schermate. Usa il codice vero (Rooms e Online); al posto della
-- rete c'è una coda, e gli altri giocatori fanno la mossa del banco.
local Rooms = require("src.net.rooms")
local Online = require("src.net.online")

local Fake = {}

local NAMES = {"Gino", "Nonna Pina", "Walter", "Don Beppe", "Ornella", "Sepp", "Dario", "Matilde"}

-- opts: n (giocatori), host (posto di chi ospita), public, seed, delay (tra una
-- mossa e l'altra), watch (chi guarda entra a partita iniziata), names.
function Fake.new(opts)
  opts = opts or {}
  local n, names = opts.n or 4, opts.names or NAMES
  local inbox, meId = {}, 1
  local rooms = Rooms.new{rng = love.math.newRandomGenerator(opts.seed or 1),
    send = function(id, msg) if id == meId then inbox[#inbox + 1] = msg end end}
  local o = Online.new{name = names[1], mode = "net", server = "127.0.0.1"}
  o.nextList = math.huge
  o.client = {state = "ready", send = function(_, msg) rooms:handle(meId, msg) end, close = function() end,
    update = function() local l = inbox; inbox = {}; return l end}
  o.server_, o.delay = rooms, opts.delay or 0.5
  for id = 1, n do
    rooms:connect(id)
    rooms:handle(id, {t = "hello", v = Rooms.VERSION, name = names[(id - 1) % #names + 1]})
  end
  local host = opts.host or 1
  rooms:handle(host, {t = "create", public = opts.public ~= false})
  local code = rooms.peers[host].room.code
  for id = 1, n do
    if id ~= host and not (opts.watch and id == meId) then rooms:handle(id, {t = "join", code = code}) end
  end
  local wait = 0
  function o:update(dt)
    local room = rooms.byCode[code]
    local m = room and room.match
    rooms:update(dt)
    if m and m.state == "play" and m.turn ~= (self.autoMe and -1 or meId) then
      wait = wait + dt
      if wait > self.delay then wait = 0; rooms:handle(m.turn, {t = "auto"}) end
    end
    Online.update(self, dt)
  end
  function o:match() return rooms.byCode[code] and rooms.byCode[code].match end
  function o:startMatch(lives)
    rooms:handle(host, {t = "start"})
    local m = self:match()
    for id, l in pairs(lives or {}) do m.lives[id] = l end
    if opts.watch then rooms:handle(meId, {t = "join", code = code}) end
  end
  return o
end

return Fake

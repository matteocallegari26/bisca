-- Trasferimento dei dati tra due dispositivi nella stessa rete.
-- Chi invia apre una porta e mostra un codice di 8 cifre (vale una volta sola
-- e per 10 minuti); chi riceve si collega, prende partita e record, li
-- controlla, li salva, li rilegge e solo allora manda l'OK. Chi invia cancella
-- solo con un OK che combacia: se qualcosa va storto, non cancella niente.
--   chi riceve → {t = "want", n = numero del codice, v = versione}
--   chi invia  → {t = "data", run, record, sum}  oppure  {t = "error", key}
--   chi riceve → {t = "ok", sum}
-- Tutto passa da update(): niente thread.
local enet = require("enet")
local Codec = require("src.net.codec")
local Code = require("src.net.transfer_code")
local Ports = require("src.net.ports")
local Bundle = require("src.core.bundle")
local Save = require("src.save")

-- TRIES: codici sbagliati che chi invia accetta prima di buttare il codice (il
-- numero a caso dentro il codice va da 0 a 149: chi li prova tutti si ferma qui).
local Transfer = {LIFE = 600, CONNECT = 6, WAIT = 15, TRIES = 10}

local KEYS = {["transfer.badCode"] = true, ["transfer.noAnswer"] = true, ["transfer.used"] = true,
  ["transfer.version"] = true, ["transfer.dropped"] = true, ["transfer.bad"] = true, ["transfer.expired"] = true}

local function version() return require("src.net.rooms").VERSION end

-- Le funzioni dei salvataggi lavorano sul dispositivo giusto (in prova sul
-- PC: due copie con salvataggi separati, --prefisso).
local function with(prefix, fn, ...)
  if not prefix then return fn(...) end
  local old = Save.prefix
  Save.prefix = prefix
  local ok, a, b = pcall(fn, ...)
  Save.prefix = old
  if not ok then error(a, 0) end
  return a, b
end

local function send(peer, msg) peer:send(Codec.encode(msg), 0, "reliable") end

local function service(host, fn)
  if not host then return end
  local ok, ev = pcall(host.service, host, 0)
  while ok and ev do
    fn(ev)
    if not host then return end
    ok, ev = pcall(host.service, host, 0)
  end
end

-- Chiude subito, facendo partire quello che è in coda.
local function shut(x)
  if not x.host then return end
  pcall(function()
    x.host:flush()
    for _, p in ipairs(x.peers or {x.peer}) do pcall(p.disconnect_now, p) end
    x.host:flush()
  end)
  x.host:destroy()
  x.host = nil
end

---------------------------------------------------------------- chi invia
local Sender = {}
Sender.__index = Sender

function Transfer.sender(opts)
  local s = setmetatable({state = "waiting", now = opts.now or love.timer.getTime, prefix = opts.prefix, peers = {}}, Sender)
  local ports = opts.ports or Ports
  local rng = opts.rng or love.math.newRandomGenerator(os.time())
  s.nonce = rng:random(0, 149)
  s.t0 = s.now()
  if opts.ip then
    for off = 0, 9 do
      local ok, host = pcall(enet.host_create, "*:" .. (ports.transfer + off), 4, 1)
      if ok and host then s.host, s.offset = host, off; break end
    end
  end
  if not s.host then
    s.state, s.errKey = "error", "transfer.noNet"
    return s
  end
  s.code = Code.make(opts.ip, s.offset, s.nonce)
  return s
end

function Sender:left()
  if self.state ~= "waiting" and self.state ~= "sending" then return 0 end
  return math.max(0, Transfer.LIFE - (self.now() - self.t0))
end

function Sender:fail(key)
  self.state, self.errKey = "error", key
  shut(self)
end

function Sender:receive(peer, m)
  if m.t == "want" then
    if self.used then return send(peer, {t = "error", key = "transfer.used"}) end
    if m.n ~= self.nonce then
      send(peer, {t = "error", key = "transfer.badCode"})
      self.wrong = (self.wrong or 0) + 1
      if self.wrong >= Transfer.TRIES then
        -- il codice non vale più; la porta si chiude appena "codice sbagliato" è arrivato
        self.state, self.errKey, self.closing, self.closedAt = "error", "transfer.locked", peer, self.now()
        peer:disconnect_later()
      end
      return
    end
    if m.v ~= version() then return send(peer, {t = "error", key = "transfer.version"}) end
    -- il codice è consumato: da qui in poi vale solo per questo collegamento
    self.used, self.active = true, peer
    local b = with(self.prefix, Bundle.collect)
    self.sum = Bundle.sum(b)
    local data = Codec.encode({t = "data", run = b.run, record = b.record, sum = self.sum})
    if #data > Codec.MAX then
      send(peer, {t = "error", key = "transfer.bad"})
      return self:fail("transfer.bad")
    end
    peer:send(data, 0, "reliable")
    self.state = "sending"
  elseif m.t == "ok" and peer == self.active and self.state == "sending" then
    if m.sum ~= self.sum then return self:fail("transfer.bad") end
    with(self.prefix, Bundle.clear)
    self.state = "done"
    shut(self)
  end
end

function Sender:update()
  if self.closing then
    local gone = false
    service(self.host, function(ev) if ev.type == "disconnect" and ev.peer == self.closing then gone = true end end)
    if gone or self.now() - self.closedAt >= 2 then shut(self); self.closing = nil end
    return
  end
  if self.state ~= "waiting" and self.state ~= "sending" then return end
  service(self.host, function(ev)
    if ev.type == "connect" then
      ev.peer:timeout(32, 5000, 10000)
      self.peers[#self.peers + 1] = ev.peer
    elseif ev.type == "receive" then
      local m = Codec.decode(ev.data)
      if m then self:receive(ev.peer, m) end
    elseif ev.type == "disconnect" then
      if ev.peer == self.active and self.state == "sending" then self:fail("transfer.dropped") end
    end
  end)
  -- allo scadere: se il trasferimento non è partito, il codice non vale più
  if self.state == "waiting" and self.now() - self.t0 >= Transfer.LIFE then
    self.state, self.errKey = "expired", "transfer.expired"
    shut(self)
  end
end

-- Annullare non cancella niente e libera la porta.
function Sender:cancel()
  if self.state == "waiting" or self.state == "sending" then self.state = "cancelled" end
  self.closing = nil
  shut(self)
end

---------------------------------------------------------------- chi riceve
local Receiver = {}
Receiver.__index = Receiver

function Transfer.receiver(code, opts)
  local where = Code.read(Code.clean(code), opts.ip)
  if not where then return nil, "transfer.badCode" end
  local r = setmetatable({state = "connecting", now = opts.now or love.timer.getTime, prefix = opts.prefix, nonce = where.nonce}, Receiver)
  r.t0 = r.now()
  -- la porta è quella del codice; in prova le porte sono altre (opts.ports)
  local port = where.port - Ports.transfer + (opts.ports or Ports).transfer
  r.host = enet.host_create(nil, 1, 1)
  local ok, peer = pcall(function() return r.host:connect(where.ip .. ":" .. port, 1) end)
  if not ok or not peer then
    r.host:destroy(); r.host = nil
    return nil, "transfer.badCode"
  end
  r.peer = peer
  return r
end

function Receiver:fail(key)
  self.state, self.errKey = "error", KEYS[key] and key or "transfer.bad"
  shut(self)
end

-- Salva, rilegge e solo allora manda l'OK. Da qui i dati sono anche qui:
-- se l'OK si perde, restano su entrambi i dispositivi (meglio un doppione).
function Receiver:save()
  self.state = "saving"
  if not with(self.prefix, Bundle.apply, self.bundle) then return self:fail("transfer.bad") end
  send(self.peer, {t = "ok", sum = Bundle.sum(self.bundle)})
  self.state = "done"
  pcall(function() self.host:flush(); self.peer:disconnect_later() end)
end

function Receiver:receive(m)
  if m.t == "error" then return self:fail(m.key) end
  if m.t ~= "data" or self.state ~= "waiting" then return end
  local b = {run = type(m.run) == "string" and m.run or nil, record = type(m.record) == "string" and m.record or nil}
  if not Bundle.check(b) or Bundle.sum(b) ~= m.sum then return self:fail("transfer.bad") end
  self.bundle = b
  -- una partita in arrivo prende il posto di quella di qui: prima si chiede
  if b.run and with(self.prefix, Save.readText, "run") then
    self.state = "confirm"
  else
    self:save()
  end
end

function Receiver:update()
  local live = {connecting = true, waiting = true, confirm = true, done = true}
  if not live[self.state] or not self.host then return end
  service(self.host, function(ev)
    if ev.type == "connect" then
      self.peer:timeout(32, 5000, 10000)
      send(self.peer, {t = "want", n = self.nonce, v = version()})
      self.state, self.t0 = "waiting", self.now()
    elseif ev.type == "receive" then
      local m = Codec.decode(ev.data)
      if m then self:receive(m) end
    elseif ev.type == "disconnect" then
      if self.state == "done" then shut(self)
      elseif self.state == "connecting" then self:fail("transfer.noAnswer")
      else self:fail("transfer.dropped") end
    end
  end)
  if self.state == "connecting" and self.now() - self.t0 > Transfer.CONNECT then self:fail("transfer.noAnswer") end
  if self.state == "waiting" and self.now() - self.t0 > Transfer.WAIT then self:fail("transfer.dropped") end
end

-- "Sì": la partita di qui viene sostituita.
function Receiver:accept()
  if self.state == "confirm" then self:save() end
end

function Receiver:cancel()
  if self.state ~= "done" and self.state ~= "error" then self.state = "cancelled" end
  shut(self)
end

return Transfer

-- Trasferimento dei dati tra due dispositivi: enet vero su 127.0.0.1, orologio
-- finto, salvataggi separati per chi invia (test-a-) e chi riceve (test-b-, test-c-).
local T = require("tests.runner"); local Transfer = require("src.net.transfer"); local Code = require("src.net.transfer_code")
local Save = require("src.save"); local Serialize = require("src.core.serialize"); local Run = require("src.core.run")
local Codec = require("src.net.codec")
local PORTS = {transfer = 47690}
local clock = 0
local function now() return clock end
local function runText(seed) return Serialize.encode(Run.new{seed = seed}:serialize()) end
local function on(prefix, fn) local old = Save.prefix; Save.prefix = prefix; local r = fn(); Save.prefix = old; return r end
local function wipe() for _, p in ipairs({"test-a-", "test-b-", "test-c-"}) do on(p, function() Save.remove("run"); Save.remove("record") end) end end
local function prepare(senderRun, receiverRun)
  wipe(); clock = 0
  on("test-a-", function()
    if senderRun then Save.writeText("run", senderRun) end
    Save.write("record", {bestScore = 500, bestGiro = 4, runs = 3, sorsi = 2})
  end)
  if receiverRun then on("test-b-", function() Save.writeText("run", receiverRun) end) end
end
local function sender() return Transfer.sender{ip = "127.0.0.1", now = now, rng = love.math.newRandomGenerator(7), ports = PORTS, prefix = "test-a-"} end
local function receiver(code, prefix) return Transfer.receiver(code, {ip = "127.0.0.9", now = now, ports = PORTS, prefix = prefix or "test-b-"}) end
-- fa girare tutti finché la condizione è vera (al massimo ~3 secondi veri)
local function pump(list, cond)
  for _ = 1, 600 do
    for _, x in ipairs(list) do x:update() end
    if cond() then return true end
    love.timer.sleep(0.005)
  end
  return false
end
local function close(list) for _, x in ipairs(list) do x:cancel() end end

T.describe("trasferimento dei dati", function()
T.it("trasferimento completo: il nuovo ha i dati, il vecchio li cancella", function()
  prepare(runText(11), nil)
  local s = sender(); T.eq(s.state, "waiting"); T.eq(#s.code, 8)
  local r = receiver(s.code)
  T.ok(pump({s, r}, function() return s.state == "done" end), "chi invia finisce")
  T.eq(r.state, "done")
  T.eq(on("test-b-", function() return Save.readText("run") end), runText(11))
  T.eq(on("test-b-", function() return Save.read("record") end), {bestScore = 500, bestGiro = 4, runs = 3, sorsi = 2})
  T.eq(on("test-a-", function() return Save.readText("run") end), nil)
  T.eq(on("test-a-", function() return Save.readText("record") end), nil)
  close({s, r}); wipe()
end)
T.it("10 codici sbagliati: il codice non vale più, niente cancellato", function()
  prepare(runText(14), nil)
  local s = sender(); local tried = {}
  for k = 1, Transfer.TRIES do
    local r = receiver(Code.make("127.0.0.1", s.offset, (s.nonce + k) % 150))
    tried[#tried + 1] = r
    T.ok(pump({s, r}, function() return r.state == "error" end), "tentativo " .. k .. " respinto")
    T.eq(r.errKey, "transfer.badCode")
    if k < Transfer.TRIES then T.eq(s.state, "waiting", "dopo " .. k .. " errori il codice vale ancora") end
  end
  T.eq(s.state, "error"); T.eq(s.errKey, "transfer.locked"); T.eq(s:left(), 0)
  T.ok(pump({s, tried[#tried]}, function() return s.host == nil end), "chi invia chiude la porta")
  -- anche il codice giusto ormai non apre niente, e la partita resta qui
  local r = receiver(s.code); tried[#tried + 1] = r
  pump({s, r}, function() return r.state == "error" end)
  clock = 7; r:update(); T.eq(r.state, "error"); T.eq(r.errKey, "transfer.noAnswer")
  T.eq(on("test-a-", function() return Save.readText("run") end), runText(14))
  tried[#tried + 1] = s; close(tried); wipe()
end)
T.it("codice scaduto dopo 10 minuti: errore, niente cancellato", function()
  prepare(runText(12), nil)
  local s = sender(); clock = 599; s:update(); T.eq(s.state, "waiting"); T.ok(s:left() > 0)
  clock = 601; s:update(); T.eq(s.state, "expired"); T.eq(s:left(), 0)
  T.eq(on("test-a-", function() return Save.readText("run") end), runText(12))
  -- dopo la scadenza il codice non vale più
  local r = receiver(s.code)
  pump({s, r}, function() return r.state == "error" end)
  clock = 608; r:update(); T.eq(r.state, "error"); T.eq(r.errKey, "transfer.noAnswer")
  close({s, r}); wipe()
end)
T.it("collegamento caduto prima dell'OK: il vecchio non cancella niente", function()
  prepare(runText(13), runText(99))
  local s = sender(); local r = receiver(s.code)
  T.ok(pump({s, r}, function() return r.state == "confirm" end), "chi riceve chiede conferma")
  r:cancel()
  T.ok(pump({s}, function() return s.state == "error" end), "chi invia se ne accorge"); T.eq(s.errKey, "transfer.dropped")
  T.eq(on("test-a-", function() return Save.readText("run") end), runText(13))
  T.eq(on("test-b-", function() return Save.readText("run") end), runText(99))
  close({s}); wipe()
end)
T.it("l'OK si perde dopo il salvataggio: dati su entrambi", function()
  prepare(runText(14), nil)
  local orig = Codec.encode
  Codec.encode = function(m) if type(m) == "table" and m.t == "ok" then return "x" end return orig(m) end
  local s = sender(); local r = receiver(s.code)
  local ok = pump({s, r}, function() return r.state == "done" and s.state ~= "sending" and s.state ~= "waiting" end)
  Codec.encode = orig
  T.ok(ok); T.eq(r.state, "done"); T.ok(s.state ~= "done")
  T.eq(on("test-b-", function() return Save.readText("run") end), runText(14))
  T.eq(on("test-a-", function() return Save.readText("run") end), runText(14))
  close({s, r}); wipe()
end)
T.it("secondo dispositivo con lo stesso codice: transfer.used", function()
  prepare(runText(15), runText(98))
  local s = sender(); local r1 = receiver(s.code)
  T.ok(pump({s, r1}, function() return r1.state == "confirm" end))
  local r2 = receiver(s.code, "test-c-")
  T.ok(pump({s, r1, r2}, function() return r2.state == "error" end)); T.eq(r2.errKey, "transfer.used")
  T.eq(on("test-c-", function() return Save.readText("run") end), nil)
  r1:accept()
  T.ok(pump({s, r1}, function() return s.state == "done" end)); T.eq(r1.state, "done")
  T.eq(on("test-b-", function() return Save.readText("run") end), runText(15))
  close({s, r1, r2}); wipe()
end)
T.it("annullare libera la porta e un nuovo invio parte subito", function()
  prepare(runText(16), nil)
  local s1 = sender(); local first = Code.read(s1.code, "127.0.0.9").port
  s1:cancel(); T.eq(on("test-a-", function() return Save.readText("run") end), runText(16))
  local s2 = sender(); T.eq(s2.state, "waiting"); T.eq(Code.read(s2.code, "127.0.0.9").port, first)
  close({s2}); wipe()
end)
T.it("versione diversa: transfer.version e niente salvato", function()
  prepare(runText(17), nil)
  local orig = Codec.encode
  Codec.encode = function(m) if type(m) == "table" and m.t == "want" then m.v = "0.1" end return orig(m) end   -- chi riceve ha un'altra versione
  local s = sender(); local r = receiver(s.code)
  T.ok(pump({s, r}, function() return r.state == "error" end))
  Codec.encode = orig
  T.eq(r.errKey, "transfer.version"); T.eq(s.state, "waiting")
  T.eq(on("test-b-", function() return Save.readText("run") end), nil)
  T.eq(on("test-a-", function() return Save.readText("run") end), runText(17))
  close({s, r}); wipe()
end)
T.it("partita in arrivo e partita locale: chiede conferma prima di salvare", function()
  prepare(runText(18), runText(97))
  local s = sender(); local r = receiver(s.code)
  T.ok(pump({s, r}, function() return r.state == "confirm" end))
  T.eq(on("test-b-", function() return Save.readText("run") end), runText(97))
  T.eq(r.bundle.run, runText(18))
  r:accept()
  T.ok(pump({s, r}, function() return s.state == "done" end))
  T.eq(on("test-b-", function() return Save.readText("run") end), runText(18))
  close({s, r}); wipe()
end)
T.it("nessuno risponde all'indirizzo del codice: transfer.noAnswer entro 6 secondi", function()
  wipe(); clock = 0
  local r = receiver(Code.make("127.0.0.1", 9, 5))   -- porta 47699: nessuno
  r:update(); T.eq(r.state, "connecting")
  clock = 6.1; r:update(); T.eq(r.state, "error"); T.eq(r.errKey, "transfer.noAnswer")
  close({r})
end)
T.it("un codice che non si legge non apre niente", function()
  local r, err = Transfer.receiver("1234", {ip = "192.168.1.2"}); T.eq(r, nil); T.eq(err, "transfer.badCode")
end)
end)

-- Multigiocatore solo con l'ultima versione uscita su GitHub.
local T = require("tests.runner"); local Latest = require("src.net.latest"); local Rooms = require("src.net.rooms"); local VERSION = require("src.version")
T.describe("ultima versione", function()
T.it("confronta le versioni come numeri, non come testo", function()
  T.ok(Latest.compare("1.10", "1.9") > 0); T.ok(Latest.compare("1.2", "1.3") < 0); T.ok(Latest.compare("2.0", "1.9") > 0)
  T.eq(Latest.compare("1.2", "1.2"), 0); T.eq(Latest.compare("1.2.0", "1.2"), 0); T.ok(Latest.compare("1.2.1", "1.2") > 0)
end)
T.it("legge la versione dall'indirizzo a cui GitHub manda; se non c'è una release, niente", function()
  T.eq(Latest.fromLocation("https://github.com/x/bisca/releases/tag/v1.3"), "1.3"); T.eq(Latest.fromLocation("https://github.com/x/bisca/releases/tag/1.10.2"), "1.10.2")
  T.eq(Latest.fromLocation("https://github.com/x/bisca/releases"), nil); T.eq(Latest.fromLocation("https://github.com/x/bisca/releases/tag/prova"), nil); T.eq(Latest.fromLocation(nil), nil)
end)
T.it("vecchia: bloccata; uguale o più nuova: si gioca; non si sa: si gioca", function()
  T.eq(Latest.judge("1.3", "1.2"), "old"); T.eq(Latest.judge("1.2", "1.2"), "ok"); T.eq(Latest.judge("1.1", "1.2"), "ok"); T.eq(Latest.judge(nil, "1.2"), "unknown")
end)
T.it("nella stanza si entra solo con la stessa versione di chi ospita", function()
  T.eq(Rooms.VERSION, VERSION)
  local got = {}; local r = Rooms.new{rng = love.math.newRandomGenerator(1), send = function(id, m) got[id] = m end}
  for id, v in ipairs({VERSION, "1.1", 2, "99.0"}) do r:connect(id); r:handle(id, {t = "hello", v = v, name = "A"}) end
  T.eq(got[1].t, "welcome"); for id = 2, 4 do T.eq(got[id], {t = "error", key = "net.version"}) end
end)
end)

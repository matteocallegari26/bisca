local T = require("tests.runner"); local Rooms = require("src.net.rooms"); local Match = require("src.net.match")
local function new(opts)
  opts = opts or {}; local box = {}
  opts.rng = love.math.newRandomGenerator(opts.seed or 3)
  opts.send = function(id, msg) box[id] = box[id] or {}; table.insert(box[id], msg) end
  local r = Rooms.new(opts); r.box = box
  -- ultimo messaggio di tipo t arrivato a id
  function r.last(id, t) for i = #(box[id] or {}), 1, -1 do if box[id][i].t == t then return box[id][i] end end end
  function r.join(id, name, code) r:connect(id); r:handle(id, {t = "hello", v = Rooms.VERSION, name = name}); if code then r:handle(id, {t = "join", code = code}) end end
  function r.host(id, public) r.join(id, "Capo"); r:handle(id, {t = "create", public = public}); return r.last(id, "room").code end
  return r
end
T.describe("stanze", function()
T.it("crea: codice di 5 lettere chiare, capo e visibilità scelta", function()
  local r = new(); local code = r.host(1, true); T.ok(code:match("^[A-HJ-NP-Z][A-HJ-NP-Z][A-HJ-NP-Z][A-HJ-NP-Z][A-HJ-NP-Z]$"), code)
  local room = r.last(1, "room"); T.eq({room.public, room.host, #room.members, room.state}, {true, 1, 1, "lobby"})
end)
T.it("la lista mostra solo le pubbliche; alle private si entra solo con il codice", function()
  local r = new(); local pub, priv = r.host(1, true), r.host(2, false); r.join(3, "Ospite")
  r:handle(3, {t = "list"}); local l = r.last(3, "rooms").rooms; T.eq(#l, 1); T.eq({l[1].code, l[1].n, l[1].max, l[1].name}, {pub, 1, 8, "Capo"})
  r:handle(3, {t = "join", code = priv:lower()}); T.eq(r.last(3, "room").code, priv); T.eq(#r.last(2, "room").members, 2)
  r:handle(3, {t = "leave"}); T.eq(#r.last(2, "room").members, 1); r:handle(3, {t = "join", code = pub}); T.eq(r.last(3, "room").code, pub)
end)
T.it("pubblica/privata si cambia in stanza e a partita in corso, ma solo dal capo", function()
  local r = new(); local code = r.host(1, false); r.join(2, "Due", code); r.join(3, "Tre")
  local function listed() r:handle(3, {t = "list"}); return #r.last(3, "rooms").rooms end
  T.eq(listed(), 0); r:handle(2, {t = "visibility", public = true}); T.eq(listed(), 0)
  r:handle(1, {t = "visibility", public = true}); T.eq(listed(), 1); T.eq(r.last(2, "room").public, true)
  r:handle(1, {t = "start"}); T.eq(r.last(2, "room").state, "game"); T.eq(listed(), 1)
  r:handle(1, {t = "visibility", public = false}); T.eq(listed(), 0); T.eq(r.last(2, "room").public, false)
end)
T.it("si parte almeno in due, solo dal capo; al massimo in otto", function()
  local r = new(); local code = r.host(1, true); r:handle(1, {t = "start"}); T.eq(r.last(1, "error").key, "net.needTwo"); T.eq(r.last(1, "room").state, "lobby")
  for i = 2, 8 do r.join(i, "G" .. i, code); T.eq(#r.last(i, "room").members, i) end
  r.join(9, "G9", code); T.eq(r.last(9, "room"), nil); T.eq(r.last(9, "error").key, "net.full")
  r:handle(2, {t = "start"}); T.eq(r.last(1, "room").state, "lobby"); r:handle(1, {t = "start"}); T.eq(r.last(8, "room").state, "game")
  T.eq(#r.last(8, "ev").list[1].players, 8); local av = {}; for _, m in ipairs(r.last(1, "room").members) do T.ok(not av[m.avatar]); av[m.avatar] = true end
end)
T.it("codice sbagliato: errore; troppi tentativi: bloccato per un po'", function()
  local r = new(); local code = r.host(1, false); r.join(2, "Due"); r:handle(2, {t = "join", code = "ZZZZZ"}); T.eq(r.last(2, "error").key, "net.noRoom")
  for _ = 1, 10 do r:handle(2, {t = "join", code = "ZZZZZ"}) end; T.eq(r.last(2, "error").key, "net.tooMany")
  r:handle(2, {t = "join", code = code}); T.eq(r.last(2, "room"), nil); r:update(61); r:handle(2, {t = "join", code = code}); T.ok(r.last(2, "room"))
end)
T.it("i tentativi sbagliati contano per indirizzo: ricollegarsi non azzera il blocco", function()
  local r = new(); local code = r.host(1, false)
  for i = 1, 8 do local id = 10 + i; r:connect(id, "9.9.9.9"); r:handle(id, {t = "hello", v = Rooms.VERSION, name = "X"}); r:handle(id, {t = "join", code = "ZZZZZ"}); r:disconnect(id) end
  r:connect(30, "9.9.9.9"); r:handle(30, {t = "hello", v = Rooms.VERSION, name = "X"}); r:handle(30, {t = "join", code = code}); T.eq(r.last(30, "error").key, "net.tooMany")
  r:connect(31, "8.8.8.8"); r:handle(31, {t = "hello", v = Rooms.VERSION, name = "Y"}); r:handle(31, {t = "join", code = code}); T.ok(r.last(31, "room"))
  r:update(61); r:handle(30, {t = "join", code = code}); T.ok(r.last(30, "room")); r:update(1); T.eq(next(r.guards), nil)
end)
T.it("se il capo esce il ruolo passa, e la stanza vuota sparisce", function()
  local r = new(); local code = r.host(1, true); r.join(2, "Due", code); r:disconnect(1); T.eq(r.last(2, "room").host, 2); r:handle(2, {t = "leave"})
  r.join(3, "Tre"); r:handle(3, {t = "list"}); T.eq(r.last(3, "rooms").rooms, {}); r:handle(3, {t = "join", code = code}); T.eq(r.last(3, "error").key, "net.noRoom")
end)
T.it("il capo può allontanare un giocatore, gli altri no", function()
  local r = new(); local code = r.host(1, true); r.join(2, "Due", code); r.join(3, "Tre", code)
  r:handle(2, {t = "kick", id = 3}); T.eq(#r.last(1, "room").members, 3); r:handle(1, {t = "kick", id = 3}); T.eq(#r.last(1, "room").members, 2); T.eq(r.last(3, "left").key, "net.kicked")
  r:handle(1, {t = "kick", id = 1}); T.eq(#r.last(1, "room").members, 2)
end)
T.it("una partita intera tra tre: le mosse passano, le carte altrui no, e si torna in stanza", function()
  local r = new{seed = 8}; local code = r.host(1, true); r.join(2, "Due", code); r.join(3, "Tre", code); r:handle(1, {t = "start"})
  local room = r.byCode[code]
  for id = 1, 3 do local e = r.last(id, "ev").list[1]; T.eq(e.type, "mano"); for p in pairs(e.hands) do T.eq(p, id) end end
  for _ = 1, 20000 do
    local m = room.match; if not m or m.state == "over" then break end
    if m.state == "pause" then r:update(60)
    else local id, seat = m.turn, m:seat(m.turn)
      if m.mano.phase == "predict" then r:handle(id, {t = "predict", n = m.mano:legalPredictions(seat)[1]}) else r:handle(id, {t = "play", card = m.mano.hands[seat][1].id}) end
    end
  end
  T.eq(r.last(1, "room").state, "lobby"); local e = r.last(2, "ev").list; T.eq(e[#e].type, "matchEnd")
  r:handle(1, {t = "start"}); T.eq(r.last(3, "room").state, "game")
end)
T.it("chi entra a partita in corso guarda; chi gioca e se ne va viene eliminato", function()
  local r = new(); local code = r.host(1, true); r.join(2, "Due", code); r.join(3, "Tre", code); r:handle(1, {t = "start"}); r.join(4, "Quattro", code)
  local s = r.last(4, "ev").list[1]; T.eq(s.type, "snapshot"); T.eq(s.hands, {}); T.eq(#r.last(1, "room").members, 4)
  r:handle(4, {t = "predict", n = 1}); r:disconnect(2); r:disconnect(3); T.eq(r.last(1, "ev").list[1].winner, 1); T.eq(r.last(1, "room").state, "lobby")
end)
T.it("nomi ripuliti, versione diversa rifiutata, messaggi strani ignorati", function()
  local r = new(); r.join(1, "  Ma\0tteo<\240\159\152\128>abcdefghilmno  "); r:handle(1, {t = "create", public = true}); T.eq(r.last(1, "room").members[1].name, "Matteo<>abcd")
  r.join(2, "\1\2"); r:handle(2, {t = "create"}); T.ok(#r.last(2, "room").members[1].name > 0); T.eq(r.last(2, "room").public, false)
  r:connect(3); r:handle(3, {t = "hello", v = 999, name = "x"}); T.eq(r.last(3, "error").key, "net.version"); r:handle(3, {t = "create"}); T.eq(r.last(3, "room"), nil)
  for _, m in ipairs({{}, {t = "boh"}, {t = 5}, {t = "join"}, {t = "join", code = {}}, {t = "kick", id = "a"}, {t = "predict"}, {t = "play", card = {}}, {t = "hello"}, {t = "visibility"}, {t = "auto"}}) do r:handle(1, m); r:handle(99, m) end
  r:disconnect(99)
end)
T.it("in rete locale solo chi ospita crea, e quando esce la stanza chiude per tutti", function()
  local r = new{owner = 1}; local code = r.host(1, true); r.join(2, "Due"); r:handle(2, {t = "create"}); T.eq(r.last(2, "room"), nil)
  r:handle(2, {t = "join", code = code}); r:handle(1, {t = "leave"}); T.eq(r.last(2, "left").key, "net.hostLeft"); T.eq(next(r.byCode), nil)
end)
end)

-- Prove con connessioni vere su questo computer (nessuna finestra).
local T = require("tests.runner"); local Server = require("src.net.server"); local Online = require("src.net.online")
local function pump(objs, cond, secs)
  local t0 = love.timer.getTime(); local last = t0
  while love.timer.getTime() - t0 < (secs or 8) do
    local now = love.timer.getTime(); local dt = now - last; last = now
    for _, o in ipairs(objs) do if o.step then o:step(0) else o:update(dt) end end
    if cond() then return true end
    love.timer.sleep(0.002)
  end
  return false
end
local PORTS = {port = 48650, search = 48660}   -- diverse da quelle del gioco, che può essere aperto
local function player(name, mode, server) return Online.new{name = name, mode = mode or "lan", server = server, ports = PORTS} end
local function shutdown(list) for _, o in ipairs(list) do o:close() end end
T.describe("rete", function()
T.it("rete locale: ospita, lista, entra dalla lista e con il codice, partita intera", function()
  local a, b, c = player("Anna"), player("Bruno"), player("Carla"); local all = {a, b, c}
  a:open(); b:open(); c:open(); a:create(true); T.ok(pump(all, function() return a.room end), "crea: " .. tostring(a.error)); T.ok(a:isHost())
  T.ok(pump(all, function() return #b.rooms == 1 end), "lista"); T.eq({b.rooms[1].name, b.rooms[1].n, b.rooms[1].code}, {"Anna", 1, a.room.code})
  b:join(b.rooms[1]); T.ok(pump(all, function() return b.room and #a.room.members == 2 end), "entra dalla lista: " .. tostring(b.error)); T.ok(not b:isHost())
  a:setPublic(false); T.ok(pump(all, function() return b.room.public == false and #c.rooms == 0 end), "privata sparisce dalla lista")
  c:join(a.room.code:lower()); T.ok(pump(all, function() return c.room end), "entra con il codice: " .. tostring(c.error))
  a:start(); local over = {}
  local function play(o)
    for _, e in ipairs(o:takeEvents()) do
      if e.type == "turn" and e.player == o.me then o:send{t = "auto"} elseif e.type == "matchEnd" then over[o] = e.winner end
    end
  end
  -- con una vita a testa basta poco: il riepilogo tra le mani si accorcia per la prova
  local Match = require("src.net.match"); T.ok(Match.PAUSE > 0)
  T.ok(pump(all, function() for _, o in ipairs(all) do play(o) end; return a.room.state == "game" and a.sawEvents and b.sawEvents and c.sawEvents end), "la partita parte")
  b:leave(); T.ok(pump({a, c, b}, function() play(a); play(c); return #a.room.members == 2 end), "uno esce")
  c:leave(); T.ok(pump({a, c}, function() play(a); return over[a] end), "resta uno: ha vinto"); T.eq(over[a], a.me)
  b:join(a.room.code); T.ok(pump(all, function() return b.room end), "rientra: " .. tostring(b.error))
  a:leave(); T.ok(pump({a, b}, function() return not b.room and b.left end), "chi ospita chiude"); T.eq(b.left, "net.hostLeft")
  shutdown(all)
end)
T.it("rete locale: codice inesistente, messaggio chiaro", function()
  local a = player("Anna"); a:open(); a:join("ZZZZZ"); T.ok(pump({a}, function() return a.error end)); T.eq(a.error, "net.noRoom"); T.eq(a.busy, nil); a:close()
end)
T.it("dati strani da un altro PC: elenco e stanza ripuliti o scartati", function()
  local o = player("Anna", "net", "127.0.0.1"); local box = {}; o.nextList = math.huge
  o.client = {state = "ready", send = function() end, close = function() end, update = function() local b = box; box = {}; return b end}
  box = {{t = "rooms", rooms = {{code = "ABCDE", name = "Ok\1\2", n = 2, max = 8, state = "game"}, {code = "ABCDE"}, {code = 5, name = "x", n = 1, max = 8}, 7, {code = "zzzzz", name = "", n = 1, max = 8, state = {}}}}}
  o:update(0); T.eq(#o.rooms, 2); T.eq({o.rooms[1].name, o.rooms[1].state}, {"Ok", "game"}); T.eq({o.rooms[2].code, o.rooms[2].state}, {"ZZZZZ", "lobby"})
  box = {{t = "rooms"}, {t = "room", code = "ABCDE"}, {t = "room", code = "ABCDE", host = 1, members = {{id = 1, name = "a", avatar = 99}}}, {t = "ev"}, {t = "left", key = 5}, {t = "error"}, {t = {}}}
  o:update(0); T.eq(o.room, nil)
  box = {{t = "room", code = "ABCDE", host = 1, public = true, state = "lobby", members = {{id = 1, name = "a\3", avatar = 2}}}}; o:update(0); T.eq(o.room.members[1].name, "a"); T.eq(o.room.max, 8)
end)
T.it("rete locale: la stanza che ho chiuso io non resta nella lista", function()
  local a, b = player("Anna"), player("Bruno"); a:open(); b:open(); a:create(true); T.ok(pump({a, b}, function() return a.room and #b.rooms == 1 end)); a.found[a.room.code] = {code = a.room.code, seen = a.t}
  a:leave(); a:update(0); T.eq(#a.rooms, 0); shutdown({a, b})
end)
T.it("internet: lista, crea, codice, capo che passa", function()
  local s = Server.new{port = PORTS.port + 5}; local addr = "127.0.0.1:" .. s.port
  local a, b = player("Anna", "net", addr), player("Bruno", "net", addr); local all = {s, a, b}; a:open(); b:open(); a:create(true)
  T.ok(pump(all, function() return a.room and #b.rooms == 1 end), tostring(a.error)); b:join(b.rooms[1]); T.ok(pump(all, function() return b.room end))
  a:leave(); T.ok(pump(all, function() return b:isHost() end)); T.eq(a.room, nil); b:setPublic(false); T.ok(pump(all, function() return #a.rooms == 0 end))
  a:join(b.room.code); T.ok(pump(all, function() return a.room end)); shutdown({a, b}); T.ok(pump({s}, function() return next(s.rooms.byCode) == nil end), "stanza vuota tolta"); s:close()
end)
T.it("internet: server spento o indirizzo sbagliato, messaggio chiaro", function()
  for _, addr in ipairs({"127.0.0.1:48699", "", "non un indirizzo", "host:99999999"}) do
    local a = player("Anna", "net", addr); a.connectTimeout = 0.5; a:open(); a:create(true); T.ok(pump({a}, function() return a.error end, 6), addr); T.ok(a.error == "net.noServer" or a.error == "net.badAddress", a.error); a:close()
  end
end)
T.it("il server resiste a dati a caso e a chi manda troppo", function()
  local s = Server.new{port = PORTS.port + 6}; local enet = require("enet"); local h = enet.host_create(); local p = h:connect("127.0.0.1:" .. s.port)
  local up, down = false, false; local rng = love.math.newRandomGenerator(1)
  local fake = {step = function() local e = h:service(0); if e and e.type == "connect" then up = true elseif e and e.type == "disconnect" then down = true end end}
  T.ok(pump({s, fake}, function() return up end)); p:send("{{{{"); p:send(("x"):rep(50000)); p:send(""); for _ = 1, 400 do p:send(string.char(rng:random(0, 255), rng:random(0, 255))) end
  T.ok(pump({s, fake}, function() return down end), "chi esagera viene staccato"); T.eq(next(s.rooms.peers), nil); s:close()
end)
end)

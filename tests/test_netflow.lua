local T = require("tests.runner"); local Match = require("src.net.match"); local NetFlow = require("src.net.netflow"); local Rooms = require("src.net.rooms")
-- partita vera tra n flussi (più uno che guarda), con una scena finta che finisce subito ogni animazione
local function game(n, seed, onEvent)
  local ids = {}; for i = 1, n do ids[i] = 100 + i end
  local m = Match.new{players = ids, rng = love.math.newRandomGenerator(seed), lives = 2}
  local flows, inbox = {}, {}
  local function deliver(evs) for id in pairs(flows) do for _, e in ipairs(evs or {}) do table.insert(inbox[id], m:viewEvent(e, id)) end end end
  for i = 1, n + 1 do local id = i <= n and ids[i] or 999
    inbox[id] = {}
    flows[id] = NetFlow.new{me = id, take = function() local t = inbox[id]; inbox[id] = {}; return t end,
      send = function(msg) if msg.t == "predict" then deliver(assert(m:predict(id, msg.n), "previsione rifiutata")) elseif msg.t == "play" then deliver(assert(m:play(id, msg.card, msg.high), "giocata rifiutata")) elseif msg.t == "auto" then deliver(m:auto(id)) end end,
      onEvent = function(ev, done) if onEvent then onEvent(id, ev, flows[id]) end done() end}
  end
  return m, flows, deliver
end
T.describe("flusso in rete", function()
T.it("ognuno è il posto 1 a casa sua e la partita arriva in fondo", function()
  local ends = {}
  local m, flows, deliver = game(4, 2, function(id, ev) if ev.type == "matchEnd" then ends[id] = ev.winner end end)
  deliver(m:start())
  for _ = 1, 4000 do
    if m.state == "over" then break end
    if m.state == "pause" then deliver(m:update(100)) end
    for id, f in pairs(flows) do
      f:update(0.01); local w = f:waitingHuman()
      if w then
        T.eq(m.turn, id); T.eq(f.ids[1], id)
        if w == "predict" then local l = f.mano:legalPredictions(1); T.eq(l, m.mano:legalPredictions(m:seat(m.turn)), "stesse scelte di chi ospita"); T.ok(f:predict(l[#l])); else local c = f.mano.hands[1][1]; T.ok(f:play(c.id, require("src.core.cards").isChoice(c) or nil)) end
        T.eq(f:waitingHuman(), nil)   -- non si può rispondere due volte
      end
    end
  end
  T.eq(m.state, "over"); for id, f in pairs(flows) do for _ = 1, 5 do f:update(0.01) end T.eq(ends[id], m.alive[1], id) end
end)
T.it("la vita del matto arriva a tutti, anche a chi guarda o entra dopo", function()
  local got = {}; local m, flows, deliver = game(3, 7, function(id, ev) if ev.type == "lives" then got[id] = ev.matto end end)
  local function sync() for _, f in pairs(flows) do for _ = 1, 4 do f:update(0.01) end end end
  deliver(m:start()); sync(); local e = {}; m:endMano(e, {{pred = 5, tricks = 0}, {pred = 0, tricks = 0}, {pred = 0, tricks = 0}}); deliver(e); sync()
  local who = m.seats[1]; for id in pairs(flows) do T.eq(got[id], {who}) end
  deliver(m:update(100)); sync(); for _, f in pairs(flows) do T.eq(f.matto, {[who] = true}) end
  local late = NetFlow.new{me = 5, take = function() return {m:snapshot(5)} end, send = function() end, onEvent = function(_, d) d() end}; late:update(0.01); T.eq(late.matto, {[who] = true})
end)
T.it("posti, gettoni e prese coincidono con la partita vera", function()
  local m, flows, deliver = game(3, 7); deliver(m:start())
  for step = 1, 60 do
    for id, f in pairs(flows) do for _ = 1, 4 do f:update(0.01) end
      if m.state == "play" then
        for i, pid in ipairs(m.seats) do local p = f:seatOf(pid)
          T.eq(f.mano.predictions[p], m.mano.predictions[i]); T.eq(f.mano.tricksWon[p], m.mano.tricksWon[i]); T.eq(#f.mano.hands[p], #m.mano.hands[i])
        end
        T.eq(f.ids[f.mano.turn], m.turn); T.eq(f.mano.phase, m.mano.phase); T.eq(f.ids[f.mano.dealer], m.dealer)
      end
    end
    if m.state == "pause" then deliver(m:update(100)) elseif m.state == "over" then break else deliver(m:auto(m.turn)) end
  end
end)
T.it("chi guarda non gioca e non vede carte; chi entra dopo si allinea", function()
  local m, flows, deliver = game(3, 9); deliver(m:start()); for _ = 1, 5 do deliver(m:auto(m.turn)) end
  local box = {m:snapshot(999)}; local snap
  local late = NetFlow.new{me = 999, take = function() local t = box; box = {}; return t end, send = function() error("non deve giocare") end,
    onEvent = function(ev, done) if ev.type == "snapshot" then snap = ev end done() end}
  for _ = 1, 4 do late:update(0.01) end
  T.ok(snap); T.ok(late.watching); T.eq(late:waitingHuman(), nil); T.eq(late.mano.nPlayers, 3); T.eq(#late.mano.trick.plays, #(m.mano.trick and m.mano.trick.plays or {}))
  for p = 1, 3 do for _, c in ipairs(late.mano.hands[p]) do T.eq(c.id, 0) end end
  box = m:auto(m.turn); for i, e in ipairs(box) do box[i] = m:viewEvent(e, 999) end; for _ = 1, 4 do late:update(0.01) end; T.eq(late.ids[late.mano.turn], m.turn)
end)
T.it("finito il tempo chiede al banco di giocare, una volta sola", function()
  local sent = {}; local box = {{type = "mano", giro = 1, index = 1, handSize = 1, dealer = 2, players = {1, 2}, lives = {5, 5}, hands = {[2] = {7}}}, {type = "turn", player = 1, phase = "predict", limit = 25}}
  local f = NetFlow.new{me = 1, take = function() local t = box; box = {}; return t end, send = function(m) sent[#sent + 1] = m.t end, onEvent = function(_, d) d() end}
  for _ = 1, 5 do f:update(0.01) end; T.eq(f:waitingHuman(), "predict"); T.ok(f:timeLeft() > 24); T.eq(f.mano.hands[1][1].id, 0); T.eq(f.mano.hands[2][1].id, 7)
  f:update(26); f:update(1); T.eq(sent, {"auto"}); T.eq(f:waitingHuman(), nil)
end)
end)

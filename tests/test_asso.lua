-- L'Asso di Denari: chi lo gioca sceglie se è la carta più alta o la più bassa.
local T = require("tests.runner"); local C = require("src.core.cards"); local Mano = require("src.core.mano"); local Rng = require("src.core.rng"); local Bot = require("src.core.bot")
local Match = require("src.net.match"); local NetFlow = require("src.net.netflow"); local Rooms = require("src.net.rooms")
local Scenes = require("src.ui.scenes"); local Run = require("src.core.run"); local I18n = require("src.i18n"); local Deals = require("src.debug.deals"); local Fake = require("src.debug.fake_online")
local g = C.get; local ACE = g(4, 1)
-- mano già alle giocate: il posto 1 apre, preds = previsioni in ordine di posto
local function playing(hands, rules, preds)
  local n = #hands; local m = Mano.new{nPlayers = n, dealer = n, handSize = #hands[1], rng = Rng.new(1), rules = rules or {}, hands = hands}; m:deal()
  m.phase, m.turn, m.trick = "play", 1, {leader = 1, plays = {}}; for p = 1, n do m.predictions[p] = preds and preds[p] or 0 end
  return m
end
local function view(o) o.me = 1; o.nPlayers = o.nPlayers or 4; o.handSize = o.handSize or 3; o.rules = o.rules or {}; o.trick = o.trick or {plays = {}}; o.tricksWon = o.tricksWon or {0, 0, 0, 0}; o.predictions = o.predictions or {}; o.played = {}; o.visible = o.visible or {}; return o end
local L = {name = "prova", noise = 0, counts = true, readsPredictions = false}

T.describe("asso di denari", function()
T.it("più alta batte tutto, più bassa perde contro tutto, anche con Il Rovescio", function()
  for _, rules in ipairs({{}, {reversedSuits = true}}) do
    for id = 1, 40 do if id ~= ACE.id then
      T.ok(C.playStrength({card = ACE, high = true}, rules) > C.playStrength({card = C.byId[id]}, rules))
      T.ok(C.playStrength({card = ACE, high = false}, rules) < C.playStrength({card = C.byId[id]}, rules))
    end end
  end
  for id = 1, 40 do T.eq(C.isChoice(C.byId[id]), id == ACE.id) end
end)
T.it("la scala: gli altri assi sotto il 2 del loro seme; quello di Denari sotto l'Asso di Bastoni o sopra il Re di Denari", function()
  local function v(s, r, high) return C.playStrength({card = g(s, r), high = high}, {}) end
  T.ok(v(2, 1) < v(2, 2), "spade"); T.ok(v(1, 1) < v(1, 2), "bastoni"); T.ok(v(3, 1) < v(3, 2), "coppe")
  T.ok(v(4, 1, false) < v(1, 1)); T.ok(v(4, 1, true) > v(4, 10))
end)
T.it("la presa la vince chi lo dice più alta, qualunque sia l'ordine; chi lo dice più bassa non la prende mai", function()
  for at = 1, 3 do for _, high in ipairs({true, false}) do
    local others = {g(4, 10), g(1, 1)}; local hands = {}; for p = 1, 3 do hands[p] = {p == at and ACE or table.remove(others, 1)} end
    local m = playing(hands); local ev
    for p = 1, 3 do local want; if p == at then want = high end; ev = m:play(p, hands[p][1].id, want); T.ok(ev); T.eq(ev[1].high, want) end
    T.eq(m.tricksWon[at], high and 1 or 0, "posto " .. at); T.eq(ev[2].winner == at, high)
  end end
end)
T.it("senza scegliere non si può tirare; sulle altre carte la scelta non conta", function()
  local m = playing({{ACE, g(1, 2)}, {g(1, 3), g(3, 10)}}); T.eq(m:play(1, ACE.id), nil); T.eq(m:play(1, ACE.id, "sì"), nil); T.eq(#m.hands[1], 2); T.eq(m.turn, 1)
  T.ok(m:play(1, g(1, 2).id, true)); m:play(2, g(1, 3).id); T.eq(m.tricksWon, {0, 1})
end)

T.it("bot: lo gioca alto se deve prendere, basso se non deve", function()
  local id, high = Bot.choosePlay(view{hand = {ACE}, predictions = {1}}, L, Rng.new(1)); T.eq({id, high}, {ACE.id, true})
  id, high = Bot.choosePlay(view{hand = {ACE}, predictions = {0}}, L, Rng.new(1)); T.eq({id, high}, {ACE.id, false})
  -- deve prenderle tutte e il Re di Denari è già a terra… battuto solo dall'asso
  id, high = Bot.choosePlay(view{hand = {ACE, g(3, 10)}, predictions = {2}, trick = {plays = {{player = 2, card = g(4, 10)}}}}, L, Rng.new(1)); T.eq({id, high}, {ACE.id, true})
  -- non deve prendere e le altre vincerebbero
  id, high = Bot.choosePlay(view{hand = {ACE, g(3, 10)}, predictions = {0}, trick = {plays = {{player = 2, card = g(1, 2)}}}}, L, Rng.new(1)); T.eq({id, high}, {ACE.id, false})
  -- può liberarsi di una carta alta senza prendere: l'asso lo tiene
  id, high = Bot.choosePlay(view{hand = {ACE, g(3, 10)}, predictions = {0}, trick = {plays = {{player = 2, card = g(4, 5)}}}}, L, Rng.new(1)); T.eq({id, high}, {g(3, 10).id, nil})
end)
T.it("bot: l'asso giocato più alta non si batte, giocato più bassa lo battono tutte", function()
  T.eq(Bot.winProb(g(4, 10), view{hand = {g(4, 10)}, trick = {plays = {{player = 2, card = ACE, high = true}}}}, L), 0)
  T.eq(Bot.winProb(g(1, 1), view{hand = {g(1, 1)}, nPlayers = 2, trick = {plays = {{player = 2, card = ACE, high = false}}}}, L), 1)
  T.eq(Bot.winProb(ACE, view{hand = {ACE}}, L), 1)
  local p = Bot.winProb(g(4, 10), view{hand = {g(4, 10)}}, L); T.ok(p < 1 and p > 0.9, p)      -- l'asso può essere in giro
end)
T.it("bot, mano da una carta: chi ha l'asso in fronte e dice prendo non si batte; se dice di no non conta", function()
  local low = {[2] = ACE, [3] = g(1, 2), [4] = g(1, 3)}
  T.eq(Bot.predict(view{handSize = 1, visible = low, predictions = {[2] = 1}}, L, Rng.new(1), {0, 1}), 0)
  T.eq(Bot.predict(view{handSize = 1, visible = low, predictions = {[2] = 0}}, L, Rng.new(1), {0, 1}), 1)
end)
T.it("i bot con l'asso in mano centrano più spesso di quelli senza", function()
  local hit, n = {[true] = 0, [false] = 0}, {[true] = 0, [false] = 0}; local rng = Rng.new(5)
  for _ = 1, 400 do
    local m = Mano.new{nPlayers = 4, dealer = 1, handSize = 4, rng = rng, rules = {}}; m:deal(); local has = {}
    for p = 1, 4 do has[p] = false; for _, c in ipairs(m.hands[p]) do if c == ACE then has[p] = true end end end
    while m.phase ~= "done" do local p = m.turn; local v = m:viewFor(p)
      if m.phase == "predict" then m:predict(p, Bot.predict(v, L, rng, m:legalPredictions(p))) else assert(m:play(p, Bot.move(v, L, rng, m.hands[p]))) end end
    for p = 1, 4 do n[has[p]] = n[has[p]] + 1; if m.predictions[p] == m.tricksWon[p] then hit[has[p]] = hit[has[p]] + 1 end end
  end
  T.ok(hit[true] / n[true] > hit[false] / n[false], string.format("con %.2f senza %.2f", hit[true] / n[true], hit[false] / n[false]))
end)

-- mette l'asso in mano a chi deve parlare per primo, scambiandolo con chi ce l'ha
local function give(mano, seat)
  for _, h in ipairs(mano.hands) do for i, c in ipairs(h) do if c == ACE then h[i] = mano.hands[seat][1] end end end
  mano.hands[seat][1] = ACE
end
T.it("in rete: la scelta arriva a tutti, senza scelta la giocata è rifiutata, il banco sceglie da sé", function()
  local m = Match.new{players = {10, 20, 30}, rng = love.math.newRandomGenerator(3)}; m:start(); give(m.mano, m:seat(m.turn)); local first = m.turn
  while m.mano.phase == "predict" do m:auto(m.turn) end; T.eq(m.turn, first)
  T.eq(m:play(first, ACE.id), nil); T.eq(m:play(first, ACE.id, 1), nil); T.eq(m.turn, first)
  local e = m:play(first, ACE.id, true); T.eq({e[1].type, e[1].card, e[1].high}, {"play", ACE.id, true}); T.eq(m:snapshot(99).trick[1].high, true)
  while #m.mano.trickLog == 0 do m:auto(m.turn) end; T.eq(m.mano.trickLog[1].winner, m:seat(first))
  m = Match.new{players = {10, 20, 30}, rng = love.math.newRandomGenerator(3)}; m:start(); give(m.mano, m:seat(m.turn)); while m.mano.phase == "predict" do m:auto(m.turn) end
  for _ = 1, 40 do if m.state ~= "play" then break end; T.ok(m:auto(m.turn)) end
end)
T.it("in rete il messaggio con la scelta passa dalla stanza", function()
  local r = Rooms.new{rng = love.math.newRandomGenerator(1), send = function() end}
  for id = 1, 2 do r:connect(id); r:handle(id, {t = "hello", v = Rooms.VERSION, name = "A" .. id}) end
  r:handle(1, {t = "create", public = true}); r:handle(2, {t = "join", code = r.peers[1].room.code}); r:handle(1, {t = "start"}); local m = r.peers[1].room.match
  give(m.mano, m:seat(m.turn)); while m.mano.phase == "predict" do m:auto(m.turn) end; local id = m.turn
  r:handle(id, {t = "play", card = ACE.id}); T.eq(#m.mano.trick.plays, 0); r:handle(id, {t = "play", card = ACE.id, high = false}); T.eq(m.mano.trick.plays[1].high, false)
end)
T.it("in rete, mano da una carta: al suo turno chi ha l'asso lo scopre e sceglie", function()
  local m = Match.new{players = {1, 2, 3}, rng = love.math.newRandomGenerator(7), lives = 90}; local flows, inbox, seen = {}, {}, {}
  local function deliver(evs) for id in pairs(flows) do for _, e in ipairs(evs or {}) do table.insert(inbox[id], m:viewEvent(e, id)) end end end
  for id = 1, 3 do inbox[id] = {}; seen[id] = {}
    flows[id] = NetFlow.new{me = id, take = function() local t = inbox[id]; inbox[id] = {}; return t end,
      send = function(msg) if msg.t == "play" then deliver(assert(m:play(id, msg.card, msg.high), "rifiutata")) end end,
      onEvent = function(ev, done) table.insert(seen[id], ev); done() end}
  end
  deliver(m:start()); while not (m.mano.handSize == 1 and m.state == "play") do deliver(m.state == "pause" and m:update(100) or m:auto(m.turn)) end
  give(m.mano, m:seat(m.turn)); local id = m.turn; while m.mano.phase == "predict" do deliver(m:auto(m.turn)) end; T.eq(m.turn, id)
  for p = 1, 3 do for _ = 1, 400 do flows[p]:update(0.001) end end
  T.eq(flows[id]:waitingHuman(), "play"); T.ok(C.isChoice(flows[id].mano.hands[1][1])); local shown; for _, e in ipairs(seen[id]) do if e.type == "choice" then shown = e.card end end; T.eq(shown, ACE)
  for p = 1, 3 do if p ~= id then for _, e in ipairs(seen[p]) do T.ok(e.type ~= "choice") end end end
  T.ok(flows[id]:play(ACE.id, true)); for _ = 1, 20 do flows[id % 3 + 1]:update(0.05) end
  local last; for _, e in ipairs(seen[id % 3 + 1]) do if e.type == "play" then last = e end end; T.eq({last.card, last.high}, {ACE, true})
end)
end)

-- tavolo vero, giocatore vero: t.hand ha sempre l'asso
local function setup(run, o)
  local saved = {}; for k, v in pairs(G) do saved[k] = v end
  G.tween, G.fx = nil, nil; G.display = {setTheme = function() end, snap = function(v) return v end}; G.fonts = {small = {}, big = {}}
  G.settings = {get = function(k) return ({speed = 4})[k] end, set = function() end}; G.online = o
  Scenes.reset(); Scenes.register("table", require("src.ui.table.table")); Scenes.register("netTable", require("src.ui.net_table")); Scenes.register("giroEnd", {enter = function() end, update = function() end}); Scenes.register("pause", {enter = function() end, update = function() end}); G.scenes = Scenes
  if run then Scenes.switch("table", {run = run, speed = 4}) end
  return Scenes.current(), function() for k in pairs(G) do G[k] = nil end for k, v in pairs(saved) do G[k] = v end Scenes.reset() end
end
-- va avanti dicendo la prima previsione possibile finché cond() è vera
local function go(t, cond, o)
  for _ = 1, 400 * 60 do if o then o:update(1 / 60) end; Scenes.update(1 / 60); if cond() then return true end
    if t.predictButtons then for _, b in ipairs(t.predictButtons) do if b.enabled then b.onClick(); break end end end end
  return false
end
local function myAce(t) for _, v in ipairs(t.hand) do if C.isChoice(v.card) then return v end end end
local function start(size)
  local r = Deals.ace(Run.new{seed = 3}, 1); if size then r.startGiro = function(x) local i = Run.startGiro(x); x.manoIndex = 5 - size; return i end end
  local t, done = setup(r); T.ok(go(t, function() return t.flow:waitingHuman() == "play" and t.mano.phase == "play" end)); return t, done
end
local function mine(t) for _, pl in ipairs(t.mano.trick and t.mano.trick.plays or {}) do if pl.player == 1 then return pl end end; local l = t.mano.trickLog[#t.mano.trickLog]; for _, pl in ipairs(l and l.plays or {}) do if pl.player == 1 then return pl end end end
T.describe("asso di denari al tavolo", function()
T.it("tirandolo escono i due tasti, niente parte finché non si sceglie", function()
  for _, high in ipairs({false, true}) do
    local t, done = start(); local ace = myAce(t); t:clickHand(ace); T.eq(t.choice, nil); t:clickHand(ace); T.ok(t.choice); T.eq(#t.hand, 5); T.eq(t.mano.turn, 1)
    T.eq({t.choice.buttons[1].tkey, t.choice.buttons[2].tkey}, {"table.aceLow", "table.aceHigh"}); T.eq({I18n.t("table.aceLow"), I18n.t("table.aceHigh")}, {"Più bassa", "Più alta"})
    for _ = 1, 60 do Scenes.update(1 / 60) end; T.ok(t.choice); t:clickHand(ace); T.eq(#t.hand, 5)
    for _, b in ipairs(t.choice.buttons) do T.ok(b.y + b.h <= 232 - 26 - 12, "sopra le carte"); T.ok(b.w >= 60 and b.w <= 100) end
    t.choice.buttons[high and 2 or 1].onClick(); T.eq(t.choice, nil); T.eq(mine(t).high, high); T.eq(mine(t).card, ACE)
    T.ok(go(t, function() for _, tc in ipairs(t.trick) do if tc.player == 1 then T.eq(tc.high, high); return true end end end)); done()
  end
end)
T.it("si cambia idea con un'altra carta o con Esc; Invio e frecce funzionano da tastiera", function()
  local t, done = start(); local ace = myAce(t); local other; for _, v in ipairs(t.hand) do if v ~= ace then other = v end end
  t:clickHand(ace); t:playSelected(); T.ok(t.choice); t:clickHand(other); T.eq(t.choice, nil); T.eq(t.selected, other); T.eq(#t.hand, 5)
  t:clickHand(ace); t:key("return"); T.ok(t.choice); t:key("escape"); T.eq(t.choice, nil); T.eq(Scenes.current(), t); t:key("right"); T.eq(mine(t), nil)
  t:key("return"); T.ok(t.choice); t:key("left"); T.eq(mine(t).high, false); done()
end)
T.it("le altre carte si tirano come prima", function()
  local t, done = start(); local other; for _, v in ipairs(t.hand) do if not C.isChoice(v.card) then other = v end end
  t:clickHand(other); t:clickHand(other); T.eq(t.choice, nil); T.eq(mine(t).card, other.card); done()
end)
T.it("mano da una carta: coperta fino al mio turno, poi si gira e si sceglie", function()
  local t, done = start(1); T.eq(t.choice, nil); T.ok(t:humanHidden()); T.eq(t.hand[1].flip, nil)
  T.ok(go(t, function() return t.choice ~= nil end)); T.ok(t.hand[1].flip); T.eq(#t.mano.hands[1], 1); t:key("escape"); T.ok(t.choice or t.hand[1], "non si annulla")
  if Scenes.current() ~= t then Scenes.pop() end; T.ok(t.choice); t.choice.buttons[2].onClick(); T.eq(t.mano.tricksWon[1] + (t.mano.phase == "play" and 1 or 0) > 0, true); T.eq(mine(t).high, true); done()
end)
T.it("La Fretta: scaduto il tempo sceglie da sé e i tasti spariscono", function()
  local t, done = start(); t.run.rules = (function(old) return function(r) local x = {}; for k, v in pairs(old(r)) do x[k] = v end; x.timer = 2; return x end end)(t.run.rules)
  t:clickHand(myAce(t)); t:clickHand(myAce(t)); T.ok(t.choice); for _ = 1, 180 do Scenes.update(1 / 60) end; T.ok(mine(t)); T.eq(t.choice, nil); done()
end)
T.it("in rete: la stessa scelta, anche nella mano da una carta con l'asso coperto", function()
  for _, last in ipairs({false, true}) do
    local o = Fake.new{n = 3, seed = 5, delay = 0.02}; local _, done = setup(nil, o); local deal = Mano.deal
    Mano.deal = function(m) local ev = deal(m); local seat = #m.hands; local me = o:match():seat(1) or seat      -- l'asso sempre a me
      for p, h in ipairs(m.hands) do for i, c in ipairs(h) do if c == ACE then h[i] = m.hands[me][1] end end end; m.hands[me][1] = ACE; return ev end
    local ok, err = pcall(function()
      o:startMatch{[1] = 90, [2] = 90, [3] = 90}; o:update(0); Scenes.switch("netTable"); local t = Scenes.current()
      T.ok(go(t, function()
        if t.flow:waitingHuman() ~= "play" then return false end
        if t.mano.handSize == 1 then return t.choice ~= nil end
        if not last then return true end
        if t.choice then t.choice.buttons[1].onClick() elseif #t.hand > 1 then t:clickHand(t.hand[1]); if not t.choice then t:clickHand(t.hand[1]) end end
      end, o))
      if last then T.eq(t.mano.handSize, 1); T.ok(t.hand[1].flip); T.eq(t.hand[1].card, ACE) else t:clickHand(myAce(t)); t:clickHand(myAce(t)) end
      T.ok(t.choice); t.choice.buttons[2].onClick(); T.eq(t.choice, nil)
      T.ok(go(t, function() for _, tc in ipairs(t.trick) do if tc.player == 1 then T.eq({tc.card, tc.high}, {ACE, true}); return true end end end, o))
      local won = t.mano.tricksWon[1]; T.ok(go(t, function() return t.mano.tricksWon[1] == won + 1 end, o))
    end)
    Mano.deal = deal; done(); if not ok then error(err, 0) end
  end
end)
end)

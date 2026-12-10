-- Schermate del multigiocatore su una stanza finta (codice vero, niente rete).
local T = require("tests.runner"); local Fake = require("src.debug.fake_online"); local Scenes = require("src.ui.scenes"); local W = require("src.ui.widgets")
local SCENES = {online = "online_menu", room = "room", netTable = "net_table", netMenu = "net_menu", options = "options", rules = "rules", title = "title"}
local function setup(o)
  local saved = {}; for k, v in pairs(G) do saved[k] = v end
  G.tween, G.fx, G.online = nil, nil, o; G.display = {setTheme = function() end, snap = function(v) return v end}; G.fonts = {small = {}, big = {}}
  G.settings = {get = function(k) return ({speed = 4})[k] end, set = function() end}
  Scenes.reset(); for n, f in pairs(SCENES) do Scenes.register(n, require("src.ui." .. f)) end; G.scenes = Scenes
  return function() for k in pairs(G) do G[k] = nil end for k, v in pairs(saved) do G[k] = v end Scenes.reset() end
end
local function run(o, cond, secs, each)
  for _ = 1, (secs or 60) * 60 do o:update(1 / 60); Scenes.update(1 / 60); if each then each() end if cond() then return true end end
  return false
end
local function name() return Scenes.current().name end
T.describe("schermate in rete", function()
T.it("dalla stanza al tavolo, partita intera, risultati e ritorno in stanza", function()
  local o = Fake.new{n = 4, seed = 5, delay = 0.02}; local done = setup(o); o:update(0); Scenes.switch("room"); Scenes.update(0)
  local room = Scenes.current(); T.ok(room.startButton.visible and room.startButton.enabled); o:startMatch{[1] = 2, [2] = 2, [3] = 2, [4] = 2}
  T.ok(run(o, function() return name() == "netTable" end, 2)); local t = Scenes.current(); local moves = 0
  local ok = run(o, function() return t.result ~= nil end, 900, function()
    local w = t.flow:waitingHuman()
    if w == "predict" and t.predictButtons then moves = moves + 1; t.predictButtons[1].onClick() elseif w == "play" and #t.hand > 1 then moves = moves + 1; t:clickHand(t.hand[1]); t:clickHand(t.selected or t.hand[1]) end
  end)
  T.ok(ok, "la partita finisce"); T.ok(moves > 3, moves); T.eq(#t.result.ranking, 4); for _, id in ipairs(t.order) do T.ok(t.livesShown[id] ~= nil) end
  T.eq(o.room.state, "lobby"); t.resultButton.onClick(); T.eq(name(), "room"); done()
end)
T.it("le vite mostrate e i posti seguono la partita vera", function()
  local o = Fake.new{n = 5, seed = 11, delay = 0.9, host = 2}; o.autoMe = true; local done = setup(o); o:startMatch(); o:update(0); Scenes.switch("netTable"); local t = Scenes.current(); local seen = 0
  run(o, function() return t.result ~= nil or seen > 2500 end, 400, function()
    local m = o:match(); local f = t.flow
    if m and m.state == "play" and t.mano and not f.sent and not f.seq:busy() and #o.events == 0 and f.giro == m.giro and f.index == m.index then
      seen = seen + 1; for id, n in pairs(m.lives) do T.eq(t.livesShown[id], n) end; T.eq(#t.ids, #m.seats); T.eq(t.run.nBots, #m.seats - 1)
      if #t.flying == 0 and t.dealt >= t:totalCards() then T.eq(#t.hand, f.watching and #m.mano.hands[1] or (m:seat(1) and #m.mano.hands[m:seat(1)])) end
    end
  end); T.ok(seen > 100, seen); done()
end)
T.it("una partita offline lasciata a metà previsione non lascia pulsanti o scritte sul tavolo in rete", function()
  local o = Fake.new{n = 3, seed = 4, delay = 0.02}; local done = setup(o); Scenes.register("table", require("src.ui.table.table"))
  Scenes.switch("table", {run = require("src.core.run").new{seed = 42}}); local off = Scenes.current()
  for _ = 1, 3000 do Scenes.update(1 / 60); if off.predictButtons then break end end; T.ok(off.predictButtons); off.hint = 2
  o.autoMe = true; o:startMatch(); o:update(0); Scenes.switch("netTable"); local t = Scenes.current(); T.ok(t ~= off)
  for _ = 1, 600 do o:update(1 / 60); Scenes.update(1 / 60); if not t.flow:waitingHuman() then T.eq(t.predictButtons, nil) end T.eq(t.hint, nil) end; done()
end)
T.it("vita del matto al tavolo: cartello con il nome giusto e cuore segnato nelle mani dopo", function()
  local I18n = require("src.i18n")
  for id, key in ipairs({"matto.you", "matto.one"}) do
    local o = Fake.new{n = 3, seed = 6, delay = 0.02}; o.autoMe = true; local done = setup(o); local l = {30, 30, 30}; l[id] = 1; o:startMatch(l); o:update(0); Scenes.switch("netTable"); local t = Scenes.current(); local note
    T.ok(run(o, function() if t.banner then note = t.banner.note end return note end, 300)); T.eq(o:match().matto, {id}); T.eq(note, I18n.t(key, {name = t:nameOf(id)}))
    T.eq(t.livesShown[id], 1); T.eq(t.mattoShown, {[id] = true}); local g = t.run.manoIndex
    T.ok(run(o, function() return t.run.manoIndex ~= g end, 60)); T.eq(t.mattoShown, {[id] = true}); done()
  end
end)
T.it("con una versione vecchia il multigiocatore è bloccato e si può solo scaricare o tornare indietro", function()
  local Latest = require("src.net.latest"); local o = Fake.new{n = 1, seed = 2}; local done = setup(o); Scenes.switch("online", {online = o}); local m = Scenes.current(); local created, opened, url = 0, false, love.system.openURL
  o.create = function() created = created + 1 end; o.join = o.create; o.room = nil; o.update = function() end; love.system.openURL = function(u) opened = u end
  local function click(b) m:update(0); m:press(b.x + 3, b.y + 3) end
  m.codeField.value = "KRTVA"
  Latest.state, Latest.version = "checking", nil; click(m.createButton); click(m.joinButton); m.codeField.focus = true; m:key("return"); T.eq(created, 0, "mentre controlla si aspetta")
  Latest.state, Latest.version = "old", "9.9"; click(m.createButton); click(m.joinButton); m:key("return"); T.eq(created, 0, "bloccato"); T.eq(opened, Latest.URL)
  opened = false; click(m.downloadButton); T.eq(opened, Latest.URL)
  Latest.state = "unknown"; click(m.createButton); click(m.joinButton); T.eq(created, 2, "senza internet si gioca in rete locale")
  Latest.state = "ok"; click(m.createButton); T.eq(created, 3)
  Latest.state, Latest.version, love.system.openURL = "idle", nil, url; done()
end)
T.it("chi entra a partita in corso guarda e poi gioca la prossima", function()
  local o = Fake.new{n = 4, seed = 2, delay = 0.02, host = 2, watch = true}; local done = setup(o); Scenes.switch("online"); o:startMatch{[2] = 1, [3] = 1, [4] = 1}; o:update(0)
  T.ok(run(o, function() return name() == "netTable" end, 3)); local t = Scenes.current(); T.ok(run(o, function() return t.mano ~= nil end, 2)); T.ok(t.flow.watching); T.ok(t:humanHidden())
  T.ok(run(o, function() return t.result ~= nil end, 600)); t:backToRoom(); T.eq(name(), "room"); o:startMatch(); T.ok(run(o, function() return name() == "netTable" and Scenes.current().mano and not Scenes.current().flow.watching end, 8)); done()
end)
T.it("pubblica o privata dal tavolo solo per chi ospita; la partita va avanti sotto il menu", function()
  local o = Fake.new{n = 3, seed = 4, delay = 0.02}; local done = setup(o); o:startMatch(); o:update(0); Scenes.switch("netTable"); local t = Scenes.current()
  run(o, function() return t.mano ~= nil end, 5); T.ok(t.visButton.visible); T.eq(o.room.public, true); t.visButton.onClick(); o:update(0); T.eq(o.room.public, false)
  t:key("escape"); T.eq(name(), "netMenu"); local before = t.t; run(o, function() return false end, 0.5); T.ok(t.t > before + 0.4)
  local menu = Scenes.current(); W.click(menu.buttons[4]); T.ok(menu.confirm); menu.confirmButtons[1].onClick(); T.eq(o.room, nil); run(o, function() return name() == "online" end, 2); T.eq(name(), "online"); done()
end)
T.it("stanza: chi non ospita non ha comandi, chi viene allontanato torna al menu con il motivo", function()
  local o = Fake.new{n = 3, seed = 4, host = 2}; local done = setup(o); o:update(0); Scenes.switch("room"); Scenes.update(0.1); local r = Scenes.current()
  T.ok(not r.startButton.visible and not r.visButtons[true].visible); for _, b in ipairs(r.kickButtons) do T.ok(not b.visible) end
  o.server_:handle(2, {t = "kick", id = 1}); run(o, function() return name() == "online" end, 1); T.eq(name(), "online"); T.eq(o.left, "net.kicked"); done()
end)
T.it("menu: codice corto non si manda, quello giusto entra; nome vuoto ne usa uno di riserva", function()
  local o = Fake.new{n = 2, seed = 4, host = 2, watch = true}; local done = setup(o); Scenes.switch("online"); local m = Scenes.current(); run(o, function() return false end, 0.1)
  T.ok(not m.joinButton.enabled); m.codeField.focus = true; m:text("ab1"); T.eq(m.codeField.value, "AB"); m.codeField:set(o.server_:list()[1].code); Scenes.update(0); T.ok(m.joinButton.enabled)
  m.nameField:set("Tizio"); T.eq(o.name, "Tizio"); m.nameField:set(""); T.ok(#o.name > 0)
  m:key("return"); run(o, function() return name() == "room" end, 1); T.eq(name(), "room"); T.eq(#o.room.members, 2); done()
end)
end)

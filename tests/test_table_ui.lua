-- Tavolo contro i bot: vite, eliminazioni e nuovi arrivi mostrati come sono.
local T = require("tests.runner"); local Run = require("src.core.run"); local Scenes = require("src.ui.scenes"); local Config = require("src.core.config"); local I18n = require("src.i18n")
local Table = require("src.ui.table.table"); local Mano = require("src.core.mano"); local Rng = require("src.core.rng")
local function setup(run)
  local saved = {}; for k, v in pairs(G) do saved[k] = v end
  G.tween, G.fx = nil, nil; G.display = {setTheme = function() end, snap = function(v) return v end}; G.fonts = {small = {}, big = {}}
  G.settings = {get = function(k) return ({speed = 4})[k] end, set = function() end}
  Scenes.reset(); Scenes.register("table", Table); Scenes.register("giroEnd", {enter = function() end, update = function() end}); Scenes.register("gameOver", {enter = function() end, update = function() end}); G.scenes = Scenes
  Scenes.switch("table", {run = run, speed = 4, autoHuman = true})
  return Scenes.current(), function() for k in pairs(G) do G[k] = nil end for k, v in pairs(saved) do G[k] = v end Scenes.reset() end
end
local function play(t, secs, cond) for _ = 1, secs * 60 do Scenes.update(1 / 60); if cond() then return true end end return false end
-- chiude la mano in corso imponendo quanto sbaglia ogni posto
local function force(t, preds)
  local m = t.flow.mano; m.phase = "done"; m.turn = nil
  for p = 1, m.nPlayers do m.predictions[p], m.tricksWon[p] = preds[p] or 0, 0 end
end
local function started(t) return play(t, 20, function() return t.mano ~= nil and not t:dealing() end) end
T.describe("tavolo contro i bot", function()
T.it("ogni bot mostra le sue vite; chi le finisce resta a 0 fino alla mano dopo, poi il posto sparisce", function()
  local r = Run.new{seed = 3}; r.mattoUsed = true; local t, done = setup(r); T.ok(started(t))
  T.eq(t:botCount(), 3); for p = 2, 4 do T.eq(t.bots[p].lives, 5) end
  force(t, {0, 5, 2, 0}); local m = t.mano; T.ok(play(t, 20, function() return t.bots[2].lives == 0 and t.bots[3].lives == 3 end)); T.ok(t:seatOut(2)); T.ok(not t:seatOut(3)); T.eq(t:botCount(), 3); T.eq(t.mano, m)
  T.ok(play(t, 20, function() return t.mano ~= m end)); T.eq(t:botCount(), 2); T.eq(t.bots[2], {who = 2, lives = 3, name = Config.botNames[2]}); T.eq(t:playerName(3), Config.botNames[3]); done()
end)
T.it("vita del matto a un bot: cartello con il suo nome, cuore segnato e il posto resta", function()
  local r = Run.new{seed = 3}; local t, done = setup(r); T.ok(started(t)); force(t, {0, 0, 5, 0}); local m = t.mano
  T.ok(play(t, 20, function() return t.banner ~= nil end)); T.eq(t.banner.note, I18n.t("matto.one", {name = Config.botNames[2]})); T.eq({t.bots[3].lives, t.bots[3].matto}, {1, true}); T.eq(t.shown.matto, false)
  T.ok(play(t, 20, function() return t.mano ~= m end)); T.eq(t:botCount(), 3); T.eq(t.bots[3].matto, true); done()
end)
T.it("vita del matto al giocatore e a un bot insieme: tutti e due sul cartello", function()
  local r = Run.new{seed = 3}; local t, done = setup(r); T.ok(started(t)); force(t, {5, 0, 5, 0})
  T.ok(play(t, 20, function() return t.banner ~= nil end)); T.eq(t.banner.note, I18n.t("matto.many", {names = I18n.t("table.you") .. ", " .. Config.botNames[2]})); T.eq({t.shown.lives, t.shown.matto}, {1, true}); done()
end)
T.it("tavolo ripulito: cartello, poi siedono bot nuovi con 5 vite e si continua", function()
  local r = Run.new{seed = 3}; r.mattoUsed = true; local t, done = setup(r); T.ok(started(t)); force(t, {0, 5, 5, 5}); local m = t.mano
  T.ok(play(t, 20, function() return t.banner ~= nil end)); T.eq(t.banner.title, I18n.t("tableWon.title")); for p = 2, 4 do T.ok(t:seatOut(p)) end
  T.ok(play(t, 20, function() return t.mano ~= m end)); T.eq(t:botCount(), 3); for p = 2, 4 do T.eq(t.bots[p].lives, 5) end; done()
end)
-- mano di prova in cui parlo per ultimo: gli altri hanno già detto la loro
local function myTurn(t, handSize, preds)
  local m = Mano.new{nPlayers = #preds + 1, dealer = 1, handSize = handSize, rng = Rng.new(1), rules = {}}; m:deal()
  for i, v in ipairs(preds) do m:predict(i + 1, v) end
  t.mano = m; t:buildPredictButtons(); local l = {}; for i, b in ipairs(t.predictButtons) do l[i] = b.enabled end; return l
end
T.it("previsione da ultimo: il numero vietato è spento e c'è scritto perché", function()
  local t, done = setup(Run.new{seed = 3}); T.ok(started(t))
  T.eq(myTurn(t, 3, {1, 1}), {true, false, true, true}); T.eq(t.predictPrompt, I18n.t("table.lastNo", {n = 1}))
  T.eq(myTurn(t, 3, {3, 1}), {true, true, true, true}); T.eq(t.predictPrompt, I18n.t("table.howMany")); done()
end)
T.it("mano da una carta: si dice solo prendo o non prendo, anche da tastiera", function()
  local t, done = setup(Run.new{seed = 3}); T.ok(started(t))
  T.eq(myTurn(t, 1, {0, 0}), {true, false}); T.eq(t.predictPrompt, I18n.t("table.lastPass"))
  T.eq({t.predictButtons[1].tkey, t.predictButtons[2].tkey}, {"table.pass", "table.take"})
  T.eq(myTurn(t, 1, {1, 0}), {false, true}); T.eq(t.predictPrompt, I18n.t("table.lastTake"))
  local said; t.flow.predict = function(_, n) said = n end; t:key("0"); T.eq(said, nil); t:key("1"); T.eq(said, 1)
  local m = Mano.new{nPlayers = 3, dealer = 3, handSize = 1, rng = Rng.new(1), rules = {}}; m:deal(); t.mano = m; t:buildPredictButtons()
  T.eq({t.predictButtons[1].enabled, t.predictButtons[2].enabled, t.predictPrompt}, {true, true, I18n.t("table.takeOrNot")}); done()
end)
T.it("giocando da soli le vite mostrate a inizio mano sono sempre quelle vere", function()
  for seed = 1, 6 do local r = Run.new{seed = seed}; local t, done = setup(r); local last, n = nil, 0
    play(t, 400, function()
      if Scenes.current() ~= t then return true end
      if t.mano and t.mano ~= last then last = t.mano; n = n + 1; T.eq(t:botCount(), t.mano.nPlayers - 1)
        for p = 2, t.mano.nPlayers do T.eq(t.bots[p].lives, r:botAt(p).lives); T.ok(t.bots[p].lives > 0); T.eq(t.bots[p].name, r:botName(p)) end end
      return false
    end); T.ok(n >= 2, n); done() end
end)
end)

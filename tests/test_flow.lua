local T = require("tests.runner"); local Run = require("src.core.run"); local Flow = require("src.flow.flow")
local Seq = require("src.flow.seq")
local function immediate() return {onEvent = function(ev, done) done() end, botDelay = function() return 0 end} end
T.describe("seq", function()
  T.it("esegue i passi in ordine e aspetta done e wait", function()
    local s = Seq.new(); local log = {}; local later
    s:add(function(done) log[#log + 1] = "a"; done() end)
    s:add(function(done) log[#log + 1] = "b"; later = done end)
    s:wait(0.5)
    s:add(function(done) log[#log + 1] = "c"; done() end)
    s:update(0); T.eq(log, {"a", "b"}); T.ok(s:busy())
    later(); later(); s:update(0.2); T.eq(log, {"a", "b"}); s:update(0.4); T.eq(log, {"a", "b", "c"}); T.ok(not s:busy())
  end)
end)
T.describe("flow", function()
T.it("un giro completo con il giocatore automatico", function()
  local r = Run.new{seed = 2}; local types = {}; local o = immediate(); o.autoHuman = true
  local base = o.onEvent; o.onEvent = function(ev, done) types[#types + 1] = ev.type; base(ev, done) end
  local f = Flow.new(r, o); f:start(); local n = 0
  while not f.finished and n < 10000 do f:update(0.1); n = n + 1 end
  T.ok(f.finished == "giroEnd" or f.finished == "gameOver"); T.eq(types[1], "giroStart"); T.eq(types[2], "deal")
  if f.finished == "giroEnd" then T.eq(types[#types], "giroEnd"); T.ok(f.lastBreakdown ~= nil); T.eq(r.manoIndex, 5) end
end)
T.it("vita del matto: si annuncia dopo le vite perse e il giro continua; la seconda volta è finita", function()
  local r = Run.new{seed = 2}; local types = {}; local f = Flow.new(r, {onEvent = function(ev, done) types[#types + 1] = ev.type; done() end, botDelay = function() return 0 end})
  local function lose() f.mano.phase = "done"; f.mano.predictions[1] = 5; f.mano.tricksWon[1] = 0; f.seq = Seq.new(); types = {}; f:closeMano(); f.seq:update(0) end
  f:start(); lose(); T.eq({types[1], types[2]}, {"miss", "matto"}); T.eq(r.lives, 1); T.eq(f.finished, nil)
  f:update(0); lose(); T.eq({types[1], types[2]}, {"miss", "gameOver"}); T.eq(f.finished, "gameOver")
end)
T.it("vite dei bot: prima le vite perse, poi punti o sbaglio, poi matto o tavolo vinto", function()
  local r = Run.new{seed = 2}; local evs = {}; local f = Flow.new(r, {onEvent = function(ev, done) evs[#evs + 1] = ev; done() end, botDelay = function() return 0 end})
  local function close(preds) f.mano.phase = "done"; for p = 1, f.mano.nPlayers do f.mano.predictions[p], f.mano.tricksWon[p] = preds[p] or 0, 0 end; f.seq = Seq.new(); evs = {}; f:closeMano(); f.seq:update(0) end
  local function types(n) local l = {}; for i = 1, n do l[i] = evs[i].type end return l end
  f:start(); close{0, 5, 1}; T.eq(types(4), {"botLives", "score", "botLivesEnd", "matto"}); T.eq(evs[4].players, {2}); T.eq(#evs[1].rows, 3)
  f:update(0); close{}; T.eq(types(2), {"score", "deal"})                       -- nessuno ha perso vite: niente da mostrare
  f:update(0); close{0, 1, 5, 5}; T.eq(types(4), {"botLives", "score", "botLivesEnd", "tableWon"}); T.eq(f.mano.nPlayers, 4)
end)
T.it("l'input umano è ignorato se non è il suo turno o se un'animazione è in corso", function()
  local r = Run.new{seed = 2}; local pending
  local f = Flow.new(r, {onEvent = function(ev, done) pending = done end, botDelay = function() return 0 end}); f:start()
  T.eq(f:predict(0), false)                       -- animazione giroStart in corso
  while pending do local d = pending; pending = nil; d(); f:update(0) end
  T.eq(f:waitingHuman(), "predict"); T.ok(f:predict(0)); T.eq(f:predict(0), false)
end)
T.it("una carta non in mano o giocata fuori turno è rifiutata", function()
  local r = Run.new{seed = 2}; local f = Flow.new(r, immediate()); f:start()
  while f:waitingHuman() ~= "predict" do f:update(0.1) end
  T.eq(f:play(f.mano.hands[1][1].id), false)
  f:predict(1)
  local guard = 0
  while f:waitingHuman() ~= "play" and guard < 1000 do f:update(0.1); guard = guard + 1 end
  T.eq(f:play(f.mano.hands[2][1].id), false)
  T.ok(f:play(f.mano.hands[1][1].id))
end)
T.it("La Fretta sceglie da sola allo scadere", function()
  local r = Run.new{seed = 2}; local f = Flow.new(r, immediate()); f:start()
  r.boss = require("src.core.bosses").byId.fretta
  while f:waitingHuman() ~= "predict" do f:update(0.1) end
  T.near(f:timeLeft(), 8, 0.11); f:update(8.2); T.ok(f.mano.predictions[1] ~= nil)
end)
end)

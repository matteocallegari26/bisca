local T = require("tests.runner"); local Match = require("src.net.match")
local function new(n, seed, opts)
  local ps = {}; for i = 1, n do ps[i] = 10 * i end
  opts = opts or {}; opts.players, opts.rng = ps, love.math.newRandomGenerator(seed or 1)
  return Match.new(opts)
end
local function find(evs, t) for _, e in ipairs(evs) do if e.type == t then return e end end end
-- gioca da sola finché stop(m) è vero, controllando ogni evento
local function run(m, stop, each)
  local evs = m:start(); local n = 0
  while true do
    for _, e in ipairs(evs) do if each then each(e) end end
    if m.state == "over" or (stop and stop(m)) then return evs end
    n = n + 1; assert(n < 200000, "partita infinita")
    if m.state == "pause" then evs = m:update(100) else evs = assert(m:auto(m.turn)) end
  end
end
T.describe("partita classica", function()
T.it("prima mano: 5 carte, 5 vite, tocca a chi segue il mazziere", function()
  local m = new(4); local evs = m:start(); local e = find(evs, "mano")
  T.eq({e.giro, e.index, e.handSize, #e.players}, {1, 1, 5, 4}); T.eq(e.lives, {[10] = 5, [20] = 5, [30] = 5, [40] = 5})
  local t = find(evs, "turn"); T.eq(t.phase, "predict"); T.eq(t.limit, Match.LIMIT.predict)
  local i; for k, id in ipairs(e.players) do if id == e.dealer then i = k end end
  T.eq(t.player, e.players[i % 4 + 1]); T.eq(m.turn, t.player)
end)
T.it("le partite da 2 a 8 giocatori finiscono con un solo vincitore", function()
  for n = 2, 8 do for seed = 1, 6 do
    local m = new(n, seed); local last; run(m, nil, function(e) if e.type == "matchEnd" then last = e end end)
    T.eq(#m.alive, 1); T.eq(last.winner, m.alive[1]); T.eq(#last.ranking, n); T.eq(last.ranking[1], last.winner)
    local seen = {}; for _, id in ipairs(last.ranking) do T.ok(not seen[id]); seen[id] = true end
  end end
end)
T.it("chi sbaglia perde la differenza e chi arriva a zero esce", function()
  local m = new(3, 3); local lives = {[10] = 5, [20] = 5, [30] = 5}
  run(m, nil, function(e)
    if e.type ~= "manoEnd" then return end
    for _, r in ipairs(e.summary) do
      T.eq(r.lost, math.min(lives[r.id], math.abs(r.pred - r.tricks)))
      local fool = false; for _, id in ipairs(e.matto or {}) do fool = fool or id == r.id end
      if not ((e.tie or fool) and lives[r.id] - r.lost == 0) then T.eq(r.lives, lives[r.id] - r.lost) else T.eq(r.lives, 1) end
      lives[r.id] = r.lives
    end
  end)
end)
-- finisce la mano in corso imponendo previsioni sbagliate (o giuste) a ciascuno
local function closeWith(m, miss)
  local s = {}; for i, id in ipairs(m.seats) do s[i] = {pred = miss[id] or 0, tricks = 0} end
  local evs = {}; m:endMano(evs, s); return find(evs, "manoEnd"), find(evs, "matchEnd")
end
T.it("si perde una vita per ogni presa di differenza, in più o in meno", function()
  local m = new(3, 1); m:start(); local e = {}; m:endMano(e, {{pred = 4, tricks = 3}, {pred = 4, tricks = 2}, {pred = 4, tricks = 5}})
  local l = {}; for _, r in ipairs(find(e, "manoEnd").summary) do l[#l + 1] = r.lives end; T.eq(l, {4, 3, 4})
end)
T.it("anche in rete l'ultimo non può pareggiare la somma, nemmeno quando sceglie il banco", function()
  for seed = 1, 4 do local m = new(5, seed); m:start(); local hands, seen = 0, nil
    for _ = 1, 4000 do
      if m.state ~= "play" then m:update(100) elseif m.turn then
        if m.mano.phase == "play" and seen ~= m.mano then seen = m.mano; hands = hands + 1
          local sum = 0; for p = 1, m.mano.nPlayers do sum = sum + m.mano.predictions[p] end; T.ok(sum ~= m.mano.handSize, "giro " .. m.giro .. " mano " .. m.index) end
        m:auto(m.turn)
      else m:update(100) end
      if hands > 8 then break end
    end; T.ok(hands > 2, hands) end
end)
T.it("vita del matto: il primo che arriva a 0 torna con 1, gli altri no, e mai due volte", function()
  local m = new(3, 1); m:start(); local e = closeWith(m, {[20] = 5}); T.eq(e.matto, {20}); T.eq(e.out, {}); T.eq(m.lives[20], 1); T.eq(#m.alive, 3)
  T.eq(find(m:update(100), "mano").matto, {20}); T.eq(m:snapshot(999).matto, {20})
  e = closeWith(m, {[30] = 5}); T.eq(e.matto, nil); T.eq(e.out, {30}); T.eq(m.lives[30], 0); m:update(100)
  local e2, over = closeWith(m, {[20] = 1}); T.eq(e2.out, {20}); T.eq(over.winner, 10); T.eq(over.ranking, {10, 20, 30})
end)
T.it("vita del matto: se i primi a cadere sono più d'uno torna ognuno di loro; chi è uscito no", function()
  local m = new(4, 1); m:start(); local e = closeWith(m, {[10] = 5, [40] = 5}); T.eq(e.matto, {10, 40}); T.eq(e.out, {}); T.eq({m.lives[10], m.lives[40]}, {1, 1})
  m = new(3, 1); m:start(); m:drop(10); e = closeWith(m, {[10] = 5}); T.eq(e.matto, nil); T.eq(e.out, {10}); m:update(100); e = closeWith(m, {[20] = 5}); T.eq(e.matto, {20}); T.eq(m.lives[20], 1)
end)
T.it("se cadono tutti insieme si fa lo spareggio con una vita", function()
  local m = new(2, 1, {lives = 1}); local evs = m:start(); local tie
  for _ = 1, 400 do
    if m.state == "over" then break end
    if m.state == "pause" then evs = m:update(100)
    else
      local legal = m.mano.phase == "predict"
      -- prevedono entrambi il massimo: almeno uno sbaglia sempre, spesso tutti e due
      evs = legal and m:predict(m.turn, m.mano.handSize) or m:auto(m.turn)
    end
    local e = find(evs, "manoEnd"); if e and e.tie then tie = e end
    if tie then break end
  end
  T.ok(tie); T.eq(#m.alive, 2); T.eq(m.lives, {[10] = 1, [20] = 1}); T.eq(#tie.out, 0)
end)
T.it("mosse fuori turno o non valide sono rifiutate senza cambiare niente", function()
  local m = new(3); m:start(); local other = m.turn == 10 and 20 or 10
  T.eq(m:predict(other, 1), nil); T.eq(m:predict(m.turn, 6), nil); T.eq(m:predict(m.turn, "x"), nil); T.eq(m:predict(999, 1), nil)
  T.eq(m:play(m.turn, 1), nil); local t = m.turn; T.ok(m:predict(t, 2)); T.ok(m.turn ~= t)
  while m.mano.phase == "predict" do m:auto(m.turn) end
  T.eq(m:play(m.turn, nil), nil); T.eq(m:play(m.turn, 41), nil)
  local foreign = m.mano.hands[m:seat(m.turn) % 3 + 1][1].id; T.eq(m:play(m.turn, foreign), nil)
end)
T.it("ognuno riceve solo le carte che può vedere", function()
  local m = new(3, 2); local e5 = find(m:start(), "mano")
  local v = m:viewEvent(e5, 20); T.eq(#v.hands[20], 5); T.eq(v.hands[10], nil); T.eq(v.hands[30], nil)
  T.eq(m:viewEvent(e5, 999).hands, {}); T.ok(e5.hands[10] ~= nil)
  local one; run(m, function() return one end, function(e) if e.type == "mano" and e.handSize == 1 then one = e end end)
  if one then
    local me = one.players[1]; local w = m:viewEvent(one, me); T.eq(w.hands[me], nil)
    for i = 2, #one.players do T.eq(#w.hands[one.players[i]], 1) end
    T.eq(m:viewEvent(one, 999).hands, {})
  end
end)
T.it("nella mano da una carta basta dire gioca: la carta non la si conosce", function()
  local m, hit = nil, false
  for seed = 1, 10 do
    m = new(3, seed); run(m, function(x) return x.mano.handSize == 1 and x.mano.phase == "play" end)
    if m.state == "play" and m.mano.handSize == 1 then hit = true; break end
  end
  T.ok(hit); local e = m:play(m.turn, 0); T.ok(e); T.eq(e[1].type, "play"); T.ok(e[1].card >= 1)
end)
T.it("scaduto il tempo gioca il banco", function()
  local m = new(2); m:start(); local t = m.turn
  T.eq(#m:update(1), 0); T.eq(m.turn, t)
  local evs = m:update(Match.LIMIT.predict + 60); T.eq(evs[1].type, "predict"); T.eq(evs[1].player, t); T.eq(evs[1].auto, true)
end)
T.it("chi se ne va finisce la mano con il banco e poi è fuori; l'ultimo rimasto vince", function()
  local m = new(3, 4); m:start(); local quit = m.turn
  m:drop(quit); local evs = m:update(3); T.eq(evs[1].player, quit)
  local ended; for _ = 1, 400 do
    if m.state == "pause" or m.state == "over" then break end
    for _, e in ipairs(m:auto(m.turn)) do if e.type == "manoEnd" then ended = e end end
  end
  T.ok(ended); T.eq(m.lives[quit], 0); for _, id in ipairs(m.alive) do T.ok(id ~= quit) end
  local rest = m.alive[1]; local e = m:drop(m.alive[2]); T.eq(m.state, "over"); T.eq(find(e, "matchEnd").winner, rest)
end)
T.it("la fotografia per chi entra dopo contiene lo stato visibile e non le carte altrui", function()
  local m = new(3, 5); m:start(); while m.mano.phase == "predict" do m:auto(m.turn) end; m:auto(m.turn)
  local s = m:snapshot(999); T.eq(s.hands, {}); T.eq(s.phase, "play"); T.eq(s.turn, m.turn); T.eq(#s.trick, 1); T.eq(s.left[s.trick[1].player], 4)
  local me = m.alive[1]; local mine = m:snapshot(me); T.eq(#mine.hands[me], #m.mano.hands[1]); T.eq(mine.predictions[me], m.mano.predictions[1])
end)
end)

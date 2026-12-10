local T = require("tests.runner"); local Run = require("src.core.run"); local J = require("src.core.jokers")
local Bosses = require("src.core.bosses"); local Config = require("src.core.config"); local Bot = require("src.core.bot")
local Serialize = require("src.core.serialize")
local function finish(run, pred, tricks)
  return run:finishMano({handSize = 3, predictions = {[1] = pred}, tricksWon = {[1] = tricks}, captured = {[1] = {}}, trickLog = {}})
end
T.describe("run", function()
T.it("stato iniziale e sequenza delle mani", function()
  local r = Run.new{seed = 42}; T.eq({r.lives, r.coins, r.nBots, r.giro}, {5, 4, 3, 0})
  T.eq(r:startGiro().boss, nil)
  local sizes = {}; for i = 1, 5 do r:newMano(); sizes[i] = r:handSize(); if i < 5 then T.eq(r:nextStep(), "mano") end end
  T.eq(sizes, {5,4,3,2,1}); T.eq(r:nextStep(), "giroEnd")
end)
T.it("vite, sorsi, punti", function()
  local r = Run.new{seed = 1}; r:startGiro(); r:newMano()
  local res = finish(r, 3, 1); T.eq(res.livesLost, 2); T.eq(r.lives, 3); T.eq(r.sorsi, 2); T.eq(r.score, 0)
  res = finish(r, 0, 0); T.eq(res.hit, true); T.eq(r.score, 10); T.eq(res.score.total, 10)
  res = finish(r, 3, 0); T.eq(res.livesLost, 3); T.eq(res.matto, {1}); T.eq(r.lives, 1); T.eq(r.gameOver, false)
  res = finish(r, 3, 0); T.eq(res.livesLost, 1); T.eq(res.matto, nil); T.eq(r.lives, 0); T.eq(r.gameOver, true)
end)
T.it("una presa in meno o in più costa una vita, due ne costano due", function()
  for _, c in ipairs({{4, 3, 4}, {4, 2, 3}, {4, 5, 4}, {0, 2, 3}, {3, 3, 5}}) do local r = Run.new{seed = 1}; r:startGiro(); r:newMano(); finish(r, c[1], c[2]); T.eq(r.lives, c[3]) end
end)
T.it("la vita del matto usata resta usata anche nel salvataggio", function()
  local r = Run.new{seed = 1}; r:startGiro(); r:newMano(); finish(r, 5, 0); T.eq(r.mattoUsed, true)
  local c = Run.deserialize(r:serialize()); T.eq(c.mattoUsed, true); T.eq(c.lives, 1)
  local t = Run.new{seed = 1}:serialize(); t.matto = nil; T.eq(Run.deserialize(t).mattoUsed, false)
end)
-- chiude una mano con le previsioni date (prese sempre 0): quanto sbaglia ogni posto
local function miss(run, preds)
  local m = {handSize = 5, predictions = {}, tricksWon = {}, captured = {{}}, trickLog = {}}
  for i = 1, run:nPlayers() do m.predictions[i], m.tricksWon[i] = preds[i] or 0, 0 end
  return run:finishMano(m)
end
local function bots(run) local l = {}; for i, b in ipairs(run.bots) do l[i] = b.lives end return l end
T.it("anche i bot hanno 5 vite e ne perdono una per ogni presa di differenza", function()
  local r = Run.new{seed = 1}; r:startGiro(); r:newMano(); T.eq(bots(r), {5, 5, 5})
  local res = miss(r, {0, 1, 3, 0}); T.eq(bots(r), {4, 2, 5}); T.eq(r.lives, 5); T.eq(r.sorsi, 0)
  T.eq(res.bots, {{player = 2, lost = 1, lives = 4, out = false}, {player = 3, lost = 3, lives = 2, out = false}, {player = 4, lost = 0, lives = 5, out = false}})
end)
T.it("un bot senza vite esce dal tavolo e il mazziere salta il suo posto", function()
  local r = Run.new{seed = 1}; r.mattoUsed = true; r:startGiro(); r:newMano()                    -- mazziere: posto 4
  local res = miss(r, {0, 5, 0, 0}); T.eq(res.bots[1], {player = 2, lost = 5, lives = 0, out = true}); T.eq(res.tableWon, nil)
  local m = r:newMano(); T.eq(m.nPlayers, 3); T.eq(m.dealer, 1); T.eq({r:botName(2), r:botName(3)}, {Config.botNames[2], Config.botNames[3]})
  m = r:newMano(); T.eq(m.dealer, 2)                                                              -- tocca al bot 2, che ora siede al posto 2
  miss(r, {0, 5}); m = r:newMano(); T.eq(m.nPlayers, 2); T.eq(r:botName(2), Config.botNames[3]); T.eq(m.dealer, 2); T.eq(r:newMano().dealer, 1)
end)
T.it("al giro dopo si siede un bot nuovo con 5 vite; gli altri tengono le loro", function()
  local r = Run.new{seed = 1}; r.mattoUsed = true; r:startGiro(); r:newMano(); miss(r, {0, 5, 2, 0}); T.eq(bots(r), {0, 3, 5}); r:endGiro(); r:startGiro(); T.eq(bots(r), {5, 3, 5})
  local who = {}; for _, b in ipairs(r.bots) do T.ok(b.who >= 1 and b.who <= 7 and not who[b.who]); who[b.who] = true end; T.ok(not who[1], "è un altro")
  T.eq(r:newMano().nPlayers, 4); r.nBots = 7; r:startGiro(); r:newMano(); miss(r, {0, 5}); r:startGiro(); who = {}
  T.eq(#r.bots, 7); for _, b in ipairs(r.bots) do T.ok(not who[b.who]); who[b.who] = true end
end)
T.it("eliminati tutti i bot si siede subito un tavolo nuovo, anche a metà giro", function()
  local r = Run.new{seed = 1}; r.mattoUsed = true; r:startGiro(); r:newMano(); local res = miss(r, {0, 5, 5, 5}); T.eq(res.tableWon, true); T.eq(r.gameOver, false)
  T.eq(r:nextStep(), "mano"); local m = r:newMano(); T.eq(m.nPlayers, 4); T.eq(bots(r), {5, 5, 5}); T.eq(r.manoIndex, 2)
end)
T.it("la vita del matto è una sola: va al primo del tavolo che arriva a 0, bot o giocatore", function()
  local r = Run.new{seed = 1}; r:startGiro(); r:newMano(); local res = miss(r, {0, 5, 0, 0}); T.eq(res.matto, {2}); T.eq(res.bots[1].lives, 1); T.eq(res.bots[1].out, false)
  T.eq(r.bots[1].matto, true); T.eq(r.mattoMine, false); T.eq(r:newMano().nPlayers, 4); res = miss(r, {5, 0, 0, 0}); T.eq(res.matto, nil); T.eq(r.gameOver, true)
  r = Run.new{seed = 1}; r:startGiro(); r:newMano(); res = miss(r, {5, 0, 5, 0}); T.eq(res.matto, {1, 3}); T.eq({r.lives, r.bots[2].lives, r.mattoMine, r.gameOver}, {1, 1, true, false})
end)
T.it("le vite dei bot restano nel salvataggio; quelli di prima e quelli rovinati rifanno il tavolo", function()
  local r = Run.new{seed = 1}; r:startGiro(); r:newMano(); miss(r, {0, 5, 2, 0}); r:endGiro()
  local c = Run.deserialize(Serialize.decode(Serialize.encode(r:serialize()))); T.eq(c.bots, r.bots); T.eq(c.mattoMine, false); c:startGiro(); T.eq(bots(c), {1, 3, 5})
  local t = r:serialize(); t.bots = nil; t.matto = true; t.mattoMine = nil; c = Run.deserialize(t); T.eq(c.mattoMine, true); c:startGiro(); T.eq(bots(c), {5, 5, 5})
  for _, bad in ipairs({5, {1, 2}, {{who = 1, lives = 5}, {who = 1, lives = 5}}, {{who = 99, lives = 5}}, {{who = 2, lives = "x"}}, {{who = 2, lives = 2.5}}, {{who = 2, lives = -3}}}) do
    t = r:serialize(); t.bots = bad; c = Run.deserialize(t); T.ok(c); c:startGiro(); T.eq(#c.bots, 3); local who = {}
    for _, b in ipairs(c.bots) do T.ok(b.lives >= 1 and b.lives <= 5 and b.lives % 1 == 0); T.ok(Config.botNames[b.who] and not who[b.who]); who[b.who] = true end
  end
end)
T.it("Salvagente, Strozzino, Avido, Oste", function()
  local r = Run.new{seed = 1}; r.jokers = {J.newInstance("salvagente")}; r:startGiro(); r:newMano()
  T.eq(finish(r, 2, 0).livesLost, 0); T.eq(finish(r, 2, 0).livesLost, 2)
  r:startGiro(); T.eq(finish(r, 1, 0).livesLost, 0)
  local s = Run.new{seed = 1}; s:startGiro(); s.boss = Bosses.byId.strozzino; s.coins = 2; finish(s, 1, 0); T.eq(s.coins, 0)
  local a = Run.new{seed = 1}; a.jokers = {J.newInstance("avido")}; a:startGiro(); finish(a, 0, 3); T.eq(a.coins, 7)
  local o = Run.new{seed = 1}; o.jokers = {J.newInstance("oste")}; o.lives = 9; o:startGiro(); finish(o, 0, 0); T.eq(o.lives, 9)
  o.lives = 4; finish(o, 0, 0); T.eq(o.lives, 5)
end)
T.it("Serie e Collezionista aggiornano lo stato", function()
  local r = Run.new{seed = 1}; r.jokers = {J.newInstance("serie"), J.newInstance("collezionista")}; r:startGiro()
  finish(r, 0, 0); finish(r, 0, 0); T.eq(r.jokers[1].state.streak, 2); T.eq(r.jokers[2].state.bonus, 8)
  finish(r, 1, 0); T.eq(r.jokers[1].state.streak, 0); T.eq(r.jokers[2].state.bonus, 8)
end)
T.it("monete di fine giro e interessi", function()
  local r = Run.new{seed = 1}; r:startGiro(); r.coins = 12; r.hitsThisGiro = 3
  local b = r:endGiro(); T.eq({b.base, b.hits, b.interest, b.boss, b.total}, {3, 3, 2, 0, 8}); T.eq(r.coins, 20)
  r.coins = 40; r.hitsThisGiro = 0; T.eq(r:endGiro().interest, 5)
end)
T.it("boss ogni 3 giri, tutti diversi; nuovo bot fino a 7", function()
  local r = Run.new{seed = 5}; local seen = {}
  for g = 1, 24 do local info = r:startGiro(); if g % 3 == 0 then T.ok(info.boss and not seen[info.boss.id]); seen[info.boss.id] = true; r:endGiro() else T.eq(info.boss, nil) end end
  T.eq(r.nBots, 7)
end)
T.it("mazziere: rotazione e Notaio", function()
  local r = Run.new{seed = 1}; r:startGiro(); T.eq(r:newMano().dealer, 4); T.eq(r:newMano().dealer, 1); T.eq(r:newMano().dealer, 2)
  r.boss = Bosses.byId.notaio; T.eq(r:newMano().dealer, 1); T.eq(r:newMano().dealer, 1)
end)
T.it("negozio", function()
  local r = Run.new{seed = 3}; r:startGiro(); r.coins = 30; local sh = r:openShop()
  T.eq(#sh.offers, 3); T.ok(sh.offers[1] ~= sh.offers[2] and sh.offers[2] ~= sh.offers[3] and sh.offers[1] ~= sh.offers[3])
  local price = Config.jokerPrice[J.byId[sh.offers[1]].rarity]
  T.ok(r:buyOffer(1)); T.eq(r.coins, 30 - price); T.eq(#r.jokers, 1); T.eq(r.shop.offers[1], false)
  T.eq(r:buyOffer(1), false)                                    -- già comprato
  T.eq(r.shop.rerollCost, 2); r:reroll(); T.eq(r.shop.rerollCost, 3)
  for _, o in ipairs(r.shop.offers) do T.ok(o == false or o ~= r.jokers[1].id) end
  r.coins = 100; T.ok(r:buyLife()); T.eq(r.shop.lifePrice, 8); r.lives = 9; T.eq(r:buyLife(), false)
  r.jokers = {J.newInstance("tesoriere"), J.newInstance("gemello")}; r.coins = 0
  T.ok(r:sellJoker(1)); T.eq(r.coins, 2); T.eq(r.jokers[1].id, "gemello")
  r.jokers = {J.newInstance("zero"), J.newInstance("gemello"), J.newInstance("oste")}; r:moveJoker(3, 1)
  T.eq({r.jokers[1].id, r.jokers[2].id, r.jokers[3].id}, {"oste", "zero", "gemello"})
  r.jokers = {}; for i = 1, 5 do r.jokers[i] = J.newInstance(J.defs[i].id) end; r.coins = 100; r:reroll()
  local idx; for i, o in ipairs(r.shop.offers) do if o then idx = i end end; T.eq(r:buyOffer(idx), false)
end)
T.it("negozio: monete insufficienti", function()
  local r = Run.new{seed = 3}; r:startGiro(); r.coins = 1; r:openShop()
  T.eq(r:buyOffer(1), false); T.eq(r:reroll(), false); T.eq(r:buyLife(), false); T.eq(r.coins, 1)
end)
T.it("Il Baro e Il Ripensamento", function()
  local r = Run.new{seed = 4}; r:startGiro(); local m = r:newMano(); m:deal()
  T.eq(r:useBaro(m, 2), nil)
  r.jokers = {J.newInstance("baro")}
  local c = r:useBaro(m, 2); T.ok(c ~= nil); local inHand = false; for _, h in ipairs(m.hands[2]) do if h == c then inHand = true end end; T.ok(inHand)
  T.eq(r:useBaro(m, 3), nil)                                    -- una volta per mano
  local m2 = r:newMano(); m2:deal(); T.ok(r:useBaro(m2, 2) ~= nil)
  r.jokers = {J.newInstance("ripensamento")}; r:startGiro()
  local m3 = r:newMano(); m3:deal()
  while m3.phase == "predict" do m3:predict(m3.turn, 1) end
  T.eq(r:useRipensamento(m3, 1), false)                         -- prima della prima presa
  for _ = 1, r:nPlayers() do m3:play(m3.turn, m3.hands[m3.turn][1].id) end
  T.ok(r:useRipensamento(m3, -1)); T.eq(r:useRipensamento(m3, 1), false)
end)
T.it("salvataggio: andata e ritorno, stesso futuro", function()
  local r = Run.new{seed = 11}; r:startGiro(); r.jokers = {J.newInstance("collezionista")}; r.jokers[1].state.bonus = 8; r:openShop()
  local copy = Run.deserialize(Serialize.decode(Serialize.encode(r:serialize())))
  T.eq(copy.jokers[1].state.bonus, 8); T.eq(copy.shop.offers, r.shop.offers); T.eq(copy.rng:random(1, 1000), r.rng:random(1, 1000))
  T.eq({copy.giro, copy.lives, copy.coins, copy.nBots, copy.seed}, {r.giro, r.lives, r.coins, r.nBots, r.seed})
  T.eq(Run.deserialize({version = 99}), nil); T.eq(Run.deserialize(nil), nil); T.eq(Run.deserialize({version = 1}), nil)
end)
T.it("partita automatica fino alla fine senza errori", function()
  local r = Run.new{seed = 7}; local guard = 0
  while not r.gameOver and r.giro < 30 do
    r:startGiro(); r:openShop()
    repeat local m = r:newMano(); m:deal()
      while m.phase ~= "done" do local p = m.turn; local v = m:viewFor(p)
        if m.phase == "predict" then m:predict(p, Bot.predict(v, Bot.level("maestro"), r.rng, m:legalPredictions(p)))
        else m:play(p, Bot.choosePlay(v, Bot.level("maestro"), r.rng) or m.hands[p][1].id) end
        guard = guard + 1; T.ok(guard < 100000) end
      for p = 1, r:nPlayers() do T.eq(#m.hands[p], 0) end
      local sum = 0; for p = 1, m.nPlayers do sum = sum + m.predictions[p] end; T.ok(sum ~= m.handSize, "la somma pareggia le carte")
      r:finishMano(m); T.ok(r.lives >= 0 and r.lives <= 9 and r.coins >= 0); for _, b in ipairs(r.bots) do T.ok(b.lives >= 0 and b.lives <= 5) end
    until r.gameOver or r:nextStep() == "giroEnd"
    if not r.gameOver then r:endGiro() end
  end
end)
T.it("L'Indovino suggerisce una previsione fissa, solo se attivo e non col Buio", function()
  local r = Run.new{seed = 5}; r:startGiro(); local m = r:newMano(); m:deal()
  T.eq(r:indovinoHint(m), nil)
  r.jokers = {J.newInstance("indovino")}
  local h = r:indovinoHint(m); T.ok(type(h) == "number" and h >= 0 and h <= 5)
  T.eq(r:indovinoHint(m), h)
  r.boss = Bosses.byId.buio; T.eq(r:indovinoHint(m), nil)
  r.boss = Bosses.byId.ladro; T.eq(r:indovinoHint(m), nil)
end)
T.it("peekBoss mostra il boss che uscirà davvero, senza consumarlo", function()
  local Run = require("src.core.run")
  local r = Run.new{seed = 9}
  local a = r:peekBoss(); T.eq(r:peekBoss(), a); T.eq(r:nextBoss(), a)
  local b = r:peekBoss(); T.eq(r:nextBoss(), b)
end)
T.it("un giro nuovo chiude il negozio", function()
  local Run = require("src.core.run")
  local r = Run.new{seed = 3}
  r:startGiro(); r:openShop(); T.ok(r.shop ~= nil)
  r:startGiro(); T.eq(r.shop, nil)
end)
T.it("salvataggio con lo stato di un jolly rovinato: niente crash, partita scartata o ripulita", function()
  local t = Run.new{seed = 4}:serialize(); t.jokers = {{id = "serie", state = 5}, {id = "avido", state = "x"}}
  local ok, r = pcall(Run.deserialize, t); T.ok(ok)
  if r then for _, j in ipairs(r.jokers) do T.eq(type(j.state), "table") end end
end)
end)

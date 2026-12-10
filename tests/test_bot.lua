local T = require("tests.runner"); local Bot = require("src.core.bot"); local C = require("src.core.cards")
local Rng = require("src.core.rng")
local function g(s, r) return C.get(s, r) end
local L = {name = "test", noise = 0, counts = true, readsPredictions = false}
local function view(o) o.me = 1; o.nPlayers = o.nPlayers or 4; o.played = o.played or {}; o.predictions = o.predictions or {}
  o.tricksWon = o.tricksWon or {[1] = 0}; o.trick = o.trick or {leader = 1, plays = {}}; o.rules = o.rules or {}; o.visible = o.visible or {}
  o.handSize = o.handSize or (o.hand and #o.hand or 1); return o end
T.describe("bot", function()
  T.it("livelli per giro", function()
    T.eq(Bot.levelForGiro(1).name, "principiante"); T.eq(Bot.levelForGiro(3).name, "esperto")
    T.eq(Bot.levelForGiro(6).name, "maestro"); T.eq(Bot.levelForGiro(20).name, "maestro")
    T.eq(Bot.level("esperto").noise, 0.15)
  end)
  T.it("probabilità estreme", function()
    T.eq(Bot.winProb(g(4,1), view{hand = {g(4,1)}}, L), 1)                -- l'Asso di Denari, se vuole
    T.eq(Bot.winProb(g(4,10), view{hand = {g(4,10), g(4,1)}}, L), 1)     -- il Re di Denari, se l'asso non è in giro
    T.ok(Bot.winProb(g(1,1), view{hand = {g(1,1)}}, L) < 0.001)           -- batte solo un Asso di Denari giocato basso
  end)
  T.it("una carta già battuta sul tavolo ha probabilità 0", function()
    local tr = {leader = 2, plays = {{player = 2, card = g(4,9)}}}
    T.eq(Bot.winProb(g(3,10), view{hand = {g(3,10)}, trick = tr}, L), 0)
  end)
  T.it("previsioni plausibili", function()
    local strong = view{hand = {g(4,10), g(4,9), g(4,7), g(3,10), g(1,1)}}
    local p = Bot.predict(strong, L, Rng.new(1), {0,1,2,3,4,5}); T.ok(p >= 2 and p <= 4, p)
    T.eq(Bot.predict(view{hand = {g(1,1), g(1,2), g(1,3)}}, L, Rng.new(1), {0,1,2,3}), 0)
  end)
  T.it("mano da una carta: guarda le carte altrui", function()
    T.eq(Bot.predict(view{handSize = 1, visible = {[2] = g(1,1), [3] = g(1,2), [4] = g(1,3)}}, L, Rng.new(1), {0,1}), 1)
    T.eq(Bot.predict(view{handSize = 1, visible = {[2] = g(4,10), [3] = g(1,2), [4] = g(1,3)}}, L, Rng.new(1), {0,1}), 0)
  end)
  T.it("gioca per centrare la previsione", function()
    local tr = {leader = 2, plays = {{player = 2, card = g(3,5)}}}
    T.eq(Bot.choosePlay(view{hand = {g(4,10), g(3,6), g(1,2)}, trick = tr, predictions = {[1] = 1}}, L, Rng.new(1)), g(3,6).id)
    T.eq(Bot.choosePlay(view{hand = {g(4,10), g(3,4), g(1,2)}, trick = tr, predictions = {[1] = 0}}, L, Rng.new(1)), g(3,4).id)
    T.eq(Bot.choosePlay(view{hand = {g(4,10), g(3,4), g(1,2)}, trick = tr, predictions = {[1] = 3}}, L, Rng.new(1)), g(4,10).id)
  end)
  T.it("quando apre e vuole perdere gioca la più bassa", function()
    T.eq(Bot.choosePlay(view{hand = {g(4,10), g(3,4), g(1,2)}, predictions = {[1] = 0}}, L, Rng.new(1)), g(1,2).id)
  end)
  T.it("non fa mai mosse illegali", function()
    local rng = Rng.new(9); local noisy = Bot.level("principiante")
    for i = 1, 500 do
      local deck = C.deck(); Rng.shuffle(deck, rng); local hand = {deck[1], deck[2], deck[3]}
      local v = view{hand = hand, predictions = {[1] = rng:random(0, 3)}, trick = {leader = 2, plays = {{player = 2, card = deck[4]}}}}
      local id = Bot.choosePlay(v, noisy, rng); T.ok(id == hand[1].id or id == hand[2].id or id == hand[3].id)
      T.ok(Bot.predict(v, noisy, rng, {0, 2}) ~= 1)
    end
  end)
end)

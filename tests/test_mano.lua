local T = require("tests.runner"); local Mano = require("src.core.mano")
local C = require("src.core.cards"); local Rng = require("src.core.rng")
local function g(s, r) return C.get(s, r) end
T.describe("mano", function()
  T.it("distribuisce senza duplicati; 8 giocatori x 5 usano tutto il mazzo", function()
    local m = Mano.new{nPlayers = 8, dealer = 1, handSize = 5, rng = Rng.new(1), rules = {}}
    local ev = m:deal(); T.eq(#ev, 40); T.eq(ev[1].player, 2)
    local seen = {}; for p = 1, 8 do T.eq(#m.hands[p], 5); for _, c in ipairs(m.hands[p]) do T.ok(not seen[c.id]); seen[c.id] = true end end
  end)
  T.it("ordine di previsione dal giocatore dopo il mazziere", function()
    local m = Mano.new{nPlayers = 4, dealer = 2, handSize = 3, rng = Rng.new(1), rules = {}}; m:deal()
    T.eq(m:predictionOrder(), {3, 4, 1, 2}); T.eq(m.turn, 3)
    T.eq(m:predict(1, 1), nil)                       -- fuori turno
    T.eq(m:predict(3, 4), nil)                       -- oltre handSize
  end)
  -- mano con il posto 1 mazziere, quindi ultimo a parlare; preds = cosa dicono gli altri, in ordine
  local function last(handSize, preds)
    local m = Mano.new{nPlayers = #preds + 1, dealer = 1, handSize = handSize, rng = Rng.new(1), rules = {}}; m:deal()
    for i, v in ipairs(preds) do T.eq(#m:legalPredictions(i + 1), handSize + 1, "chi parla prima è libero"); T.ok(m:predict(i + 1, v)) end
    T.eq(m.turn, 1); return m
  end
  T.it("l'ultimo non può dire il numero che porta la somma alle carte in mano", function()
    T.eq(last(5, {2, 1, 1}):legalPredictions(1), {0, 2, 3, 4, 5})
    T.eq(last(3, {1, 2}):legalPredictions(1), {1, 2, 3})
    T.eq(last(4, {2, 3}):legalPredictions(1), {0, 1, 2, 3, 4})
    T.eq(last(2, {0, 0, 0}):legalPredictions(1), {0, 1})
    local m = last(5, {4}); T.eq(m:predict(1, 1), nil); T.eq(m.phase, "predict"); T.ok(m:predict(1, 2)); T.eq(m.phase, "play")
  end)
  T.it("mano da una carta: se nessuno prende l'ultimo non prende, se almeno uno prende l'ultimo prende", function()
    T.eq(last(1, {0, 0, 0}):legalPredictions(1), {0})
    T.eq(last(1, {0, 1, 0}):legalPredictions(1), {1})
    T.eq(last(1, {1, 1, 0}):legalPredictions(1), {1}); T.eq(last(1, {1, 1, 1}):legalPredictions(1), {1})
    T.eq(last(1, {0, 1}):predict(1, 0), nil)
  end)
  T.it("vince la carta più forte, chi vince apre, fine mano", function()
    local m = Mano.new{nPlayers = 3, dealer = 3, handSize = 2, rng = Rng.new(1), rules = {},
      hands = {[1] = {g(1,7), g(4,1)}, [2] = {g(2,2), g(1,1)}, [3] = {g(3,10), g(1,2)}}}
    m:deal(); m:predict(1, 1); m:predict(2, 0); local pe = m:predict(3, 2)
    T.eq(pe[#pe].type, "playPhase"); T.eq(pe[#pe].leader, 1)
    T.eq(m.phase, "play"); T.eq(m.turn, 1)
    m:play(1, g(1,7).id); m:play(2, g(2,2).id); local ev = m:play(3, g(3,10).id)
    T.eq(ev[#ev].type, "trick"); T.eq(ev[#ev].winner, 3); T.eq(m.tricksWon[3], 1); T.eq(#m.captured[3], 3)
    T.eq(m.trickLog[1].winnerPlayedLast, true); T.eq(m.turn, 3)
    T.eq(m:play(1, g(4,1).id), nil)                  -- non è il suo turno
    T.eq(m:play(3, g(4,1).id), nil)                  -- carta non sua
    m:play(3, g(1,2).id); m:play(1, g(4,1).id, true); ev = m:play(2, g(1,1).id)
    T.eq(ev[#ev].type, "manoEnd"); T.eq(m.phase, "done"); T.eq(m.tricksWon[1], 1)
    T.eq(ev[#ev].summary[1], {pred = 1, tricks = 1})
    T.eq(m.turn, nil)
  end)
  T.it("mano da una carta: vedi gli altri, non te", function()
    local m = Mano.new{nPlayers = 4, dealer = 1, handSize = 1, rng = Rng.new(3), rules = {}}; m:deal()
    local v = m:viewFor(2); T.eq(v.hand, nil); T.eq(v.visible[2], nil)
    local n = 0; for _ in pairs(v.visible) do n = n + 1 end; T.eq(n, 3)
  end)
  T.it("La Nebbia nasconde all'umano le previsioni dei bot fino alla fine", function()
    local m = Mano.new{nPlayers = 3, dealer = 3, handSize = 2, rng = Rng.new(1), rules = {hidePredictions = true}}; m:deal()
    m:predict(1, 1); m:predict(2, 0)
    T.eq(m:viewFor(1).predictions[2], nil); T.eq(m:viewFor(1).predictions[1], 1); T.eq(m:viewFor(3).predictions[2], 0)
  end)
  T.it("cambio di previsione solo dopo la prima presa", function()
    local m = Mano.new{nPlayers = 2, dealer = 2, handSize = 2, rng = Rng.new(1), rules = {},
      hands = {[1] = {g(4,10), g(1,1)}, [2] = {g(1,5), g(1,6)}}}
    m:deal(); m:predict(1, 1); m:predict(2, 0)
    T.eq(m:changePrediction(1, 1), false)
    m:play(1, g(4,10).id); m:play(2, g(1,5).id)
    T.eq(m:changePrediction(1, 1), true); T.eq(m.predictions[1], 2); T.eq(m:changePrediction(1, 1), false)
  end)
end)

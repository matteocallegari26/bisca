local T = require("tests.runner"); local ScoringAnim = require("src.ui.table.scoring_anim")
local function res() return {steps = {{kind = "base"}, {kind = "card"}, {kind = "card"}, {kind = "joker"}}, fiches = 30, molt = 2, total = 60} end
T.describe("sequenza del punteggio", function()
T.it("tempi dei passi del punteggio crescenti e scalati dalla velocità", function()
  local p1 = ScoringAnim.plan(res(), 1); local p4 = ScoringAnim.plan(res(), 4)
  T.eq(#p1, 4); for i = 2, 4 do T.ok(p1[i].at > p1[i - 1].at) end; T.near(p4[4].at, p1[4].at / 4, 1e-9)
end)
T.it("i tempi seguono la tabella: carta 0,15 s, carta-jolly 0,12 s, jolly 0,35 s, totale 0,5 s dopo", function()
  local r = {steps = {{kind = "base"}, {kind = "card"}, {kind = "cardJoker"}, {kind = "joker"}}, total = 1}
  local p = ScoringAnim.plan(r, 1)
  T.near(p[1].at, 0, 1e-9); T.near(p[2].at, 0.15, 1e-9); T.near(p[3].at, 0.27, 1e-9); T.near(p[4].at, 0.62, 1e-9)
  T.near(p.finalAt, 1.12, 1e-9)
end)
T.it("play chiama i passi in ordine, poi il totale e onDone una volta", function()
  local seen, done = {}, 0
  local a = ScoringAnim.play(res(), function() done = done + 1 end, {
    step = function(s) seen[#seen + 1] = s.kind end, final = function() seen[#seen + 1] = "final" end}, 1)
  for _ = 1, 200 do a:update(0.02) end
  T.eq(table.concat(seen, ","), "base,card,card,joker,final"); T.eq(done, 1); T.ok(not a:active())
end)
T.it("skip salta alla fine: il totale una volta sola e onDone una volta sola", function()
  local finals, done = 0, 0
  local a = ScoringAnim.play(res(), function() done = done + 1 end, {final = function() finals = finals + 1 end}, 1)
  a:update(0.2); a:skip(); a:skip()
  for _ = 1, 100 do a:update(0.05) end
  T.eq(finals, 1); T.eq(done, 1); T.ok(a.skipped)
end)
end)

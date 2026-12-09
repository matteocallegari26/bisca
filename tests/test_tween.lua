local T = require("tests.runner"); local Tween = require("src.gfx.tween"); local Fx = require("src.gfx.fx")
T.describe("tween", function()
T.it("tween arriva a destinazione e richiama una volta", function()
  local tw = Tween.new(); local o = {x = 0}; local n = 0
  tw:to(o, 1, {x = 10}, "backOut", function() n = n + 1 end); tw:update(0.5); T.ok(tw:busy()); tw:update(0.6)
  T.eq(o.x, 10); T.eq(n, 1); T.ok(not tw:busy()); tw:update(1); T.eq(n, 1)
  for name, f in pairs(Tween.ease) do T.near(f(0), 0, 1e-6, name); T.near(f(1), 1, 1e-6, name) end
  local fast = Tween.new(); fast.speed = 4; local p = {x = 0}; fast:to(p, 1, {x = 1}, "linear"); fast:update(0.25); T.eq(p.x, 1)
end)
T.it("un nuovo tween sullo stesso campo sostituisce il precedente; cancel ferma senza callback", function()
  local tw = Tween.new(); local o = {x = 0, y = 0}; local n = 0
  tw:to(o, 1, {x = 10}, "linear", function() n = n + 1 end)
  tw:to(o, 1, {x = -10, y = 5}, "linear")
  tw:update(1); T.eq(o.x, -10); T.eq(o.y, 5); T.eq(n, 0)
  tw:to(o, 1, {x = 3}, "linear", function() n = n + 1 end); tw:cancel(o); tw:update(1); T.eq(o.x, -10); T.eq(n, 0)
  T.ok(not tw:busy())
end)
T.it("un callback può avviare un nuovo tween", function()
  local tw = Tween.new(); local o = {x = 0}
  tw:to(o, 0.5, {x = 1}, "linear", function() tw:to(o, 0.5, {x = 2}, "linear") end)
  tw:update(0.5); T.ok(tw:busy()); tw:update(0.5); T.eq(o.x, 2)
end)
end)
T.describe("fx", function()
T.it("particelle a pool fisso, scritte che svaniscono, scossa che si esaurisce", function()
  local fx = Fx.new()
  for _ = 1, 100 do fx:burst(10, 10, "spark", 20) end
  T.eq(fx:aliveCount() <= 512, true); T.ok(fx:aliveCount() > 0)
  fx:popText("+15", 50, 50, {1, 1, 1, 1}); T.eq(#fx.texts, 1)
  fx:shake(4, 0.3); local dx, dy = fx:offset(); T.ok(math.abs(dx) <= 4 and math.abs(dy) <= 4)
  for _ = 1, 120 do fx:update(1 / 60) end
  T.eq(fx:aliveCount(), 0); T.eq(#fx.texts, 0); T.eq({fx:offset()}, {0, 0})
end)
end)

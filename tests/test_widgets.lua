local T = require("tests.runner"); local Widgets = require("src.ui.widgets"); local Scenes = require("src.ui.scenes")
T.describe("widgets e scene", function()
T.it("hit dei pulsanti e pulsanti disabilitati", function()
  local clicked = 0; local b = Widgets.button{x = 10, y = 10, w = 40, h = 12, label = "Gioca", onClick = function() clicked = clicked + 1 end}
  T.ok(Widgets.hit(b, 10, 10)); T.ok(Widgets.hit(b, 49, 21)); T.ok(not Widgets.hit(b, 50, 21))
  T.ok(Widgets.pressButtons({b}, 20, 15)); T.eq(clicked, 1)
  b.enabled = false; T.eq(Widgets.pressButtons({b}, 20, 15), false); T.eq(clicked, 1)
  b.enabled = true; b.visible = false; T.eq(Widgets.pressButtons({b}, 20, 15), false)
end)
T.it("il tooltip resta dentro lo schermo", function()
  local x, y = Widgets.tooltipBox(470, 260, 60, 20); T.ok(x >= 2 and x + 60 <= 478); T.ok(y >= 2 and y + 20 <= 268)
  local x2, y2 = Widgets.tooltipBox(0, 0, 60, 20); T.ok(x2 >= 2 and y2 >= 2)
end)
T.it("pila delle scene: enter, leave, push e pop", function()
  local log = {}
  local function scene(n) return {enter = function(_, p) log[#log + 1] = "enter " .. n .. (p and p.tag or "") end,
                                  leave = function() log[#log + 1] = "leave " .. n end,
                                  key = function(_, k) log[#log + 1] = n .. " key " .. k end} end
  Scenes.reset(); Scenes.register("a", scene("a")); Scenes.register("b", scene("b"))
  Scenes.switch("a", {tag = "!"}); Scenes.push("b"); Scenes.key("x"); Scenes.pop(); Scenes.key("y"); Scenes.switch("b")
  T.eq(log, {"enter a!", "enter b", "b key x", "leave b", "a key y", "leave a", "enter b"})
  T.eq(Scenes.current().name, "b"); T.ok(Scenes.has("a")); T.ok(not Scenes.has("zzz"))
end)
end)

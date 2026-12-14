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
T.it("go: senza tween cambia scena subito, con tween dopo la tendina e blocca l'input", function()
  local Scenes = require("src.ui.scenes"); local Tween = require("src.gfx.tween")
  local presses = 0
  local function sc() return {press = function() presses = presses + 1 end} end
  local saved = G.tween
  G.tween = nil
  Scenes.reset(); Scenes.register("a", sc()); Scenes.register("b", sc())
  Scenes.switch("a"); Scenes.go("b"); T.eq(Scenes.current().name, "b")
  G.tween = Tween.new()
  Scenes.go("a"); T.eq(Scenes.current().name, "b"); Scenes.press(1, 1); T.eq(presses, 0)
  for _ = 1, 30 do G.tween:update(1 / 60) end
  T.eq(Scenes.current().name, "a"); T.ok(Scenes.cover > 0)
  for _ = 1, 60 do G.tween:update(1 / 60) end
  T.eq(Scenes.cover, 0); Scenes.press(1, 1); T.eq(presses, 1)
  G.tween = saved
end)
T.it("una finestra aperta sopra un'altra scena entra con un rimbalzo", function()
  local Scenes = require("src.ui.scenes"); local Tween = require("src.gfx.tween")
  local saved = G.tween
  G.tween = Tween.new()
  Scenes.reset(); Scenes.register("a", {}); Scenes.register("b", {})
  Scenes.switch("a"); T.eq(Scenes.current().appear, 1)
  Scenes.push("b"); T.eq(Scenes.current().appear, 0)
  for _ = 1, 30 do G.tween:update(1 / 60) end
  T.eq(Scenes.current().appear, 1)
  G.tween = saved
end)
T.it("campo di testo: scrive, cancella lettere accentate, rispetta il massimo e il filtro", function()
  local seen, sent = {}, nil
  local f = Widgets.field{x = 10, y = 10, w = 50, h = 14, max = 4, clean = function(s) return (s:upper():gsub("%d", "")) end, onChange = function(v) seen[#seen + 1] = v end, onSubmit = function(v) sent = v end}
  f:text("a"); T.eq(f.value, ""); T.ok(f:press(12, 12)); f:text("a"); f:text("1"); f:text("bcdef"); T.eq(f.value, "ABCD"); f:key("backspace"); T.eq(f.value, "ABC"); f:key("return"); T.eq(sent, "ABC"); T.eq(#seen, 3)
  T.ok(not f:press(0, 0)); f:text("z"); T.eq(f.value, "ABC"); T.eq(f:key("backspace"), false)
  local g = Widgets.field{x = 0, y = 0, w = 10, h = 10, text = "più"}; g.focus = true; g:key("backspace"); T.eq(g.value, "pi")
end)
T.it("sotto una finestra continuano solo le scene live", function()
  local n = {a = 0, b = 0, c = 0}; local function sc(k, live) return {live = live, update = function() n[k] = n[k] + 1 end} end
  Scenes.reset(); Scenes.register("a", sc("a", true)); Scenes.register("b", sc("b")); Scenes.register("c", sc("c"))
  Scenes.switch("a"); Scenes.update(1); Scenes.push("b"); Scenes.update(1); Scenes.push("c"); Scenes.update(1); T.eq(n, {a = 3, b = 1, c = 1})
end)
end)
T.describe("telefono", function()
local Platform = require("src.platform")
T.it("su telefono un campo toccato apre la tastiera e la chiude quando perde il cursore", function()
  local calls = {}; local old = love.keyboard.setTextInput
  love.keyboard.setTextInput = function(on) calls[#calls + 1] = on end
  Platform.force("Android")
  local a = Widgets.field{x = 10, y = 10, w = 50, h = 16}; local b = Widgets.field{x = 10, y = 40, w = 50, h = 16}
  T.ok(a:press(20, 15)); T.eq(calls, {true})
  -- si passa all'altro campo: la tastiera resta aperta
  b:press(20, 45); a:press(20, 45); T.ok(b.focus); T.ok(not a.focus); T.eq(calls[#calls], true)
  b:press(200, 200); a:press(200, 200); T.ok(not b.focus); T.eq(calls[#calls], false)
  Platform.force(nil); calls = {}
  a:press(20, 15); a:press(200, 200); T.eq(calls, {})   -- sul PC la tastiera non si tocca
  love.keyboard.setTextInput = old
end)
T.it("su telefono, mentre si scrive, il campo si vede anche in alto sopra la tastiera", function()
  local old = love.keyboard.setTextInput; love.keyboard.setTextInput = function() end
  Platform.force("Android")
  local a = Widgets.field{x = 10, y = 200, w = 50, h = 16}
  T.eq(Widgets.typing(), nil)
  a:press(20, 205); T.eq(Widgets.typing(), a)
  local x, y, w, h = Widgets.typingBox()
  T.ok(y >= 0 and y + h <= 40, "in alto, dove la tastiera non arriva"); T.ok(x >= 0 and x + w <= 480)
  a:press(300, 10); T.eq(Widgets.typing(), nil)
  Platform.force(nil)
  a:press(20, 205); T.eq(Widgets.typing(), nil, "sul PC niente barra"); a:setFocus(false)
  love.keyboard.setTextInput = old
end)
T.it("su telefono il tooltip sta sopra il dito", function()
  Platform.force("Android")
  local bx, by = Widgets.tooltipBox(200, 150, 60, 20); T.ok(by + 20 <= 150 - 12, "sopra"); T.ok(bx >= 2)
  local _, by2 = Widgets.tooltipBox(200, 10, 60, 20); T.ok(by2 >= 2)   -- in alto non c'è spazio: sotto
  Platform.force(nil)
  local _, by3 = Widgets.tooltipBox(200, 150, 60, 20); T.eq(by3, 158)  -- sul PC come prima
end)
end)

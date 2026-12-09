local T = require("tests.runner"); local Layout = require("src.ui.table.layout"); local ShopUI = require("src.ui.shop")
local Save = require("src.save"); local Run = require("src.core.run"); local Jokers = require("src.core.jokers")
local function shopWith(ids, coins)
  Save.prefix = "test-"
  local r = Run.new{seed = 3}; r.coins = coins or 30
  for _, id in ipairs(ids) do r.jokers[#r.jokers + 1] = Jokers.newInstance(id) end
  local s = setmetatable({}, {__index = ShopUI}); s:enter({run = r})
  return s, r
end
local function done() Save.remove("run"); Save.prefix = "" end
local function center(b) return b.x + b.w / 2, b.y + b.h / 2 end
T.describe("negozio", function()
T.it("indice di rilascio durante il trascinamento", function()
  local y1 = Layout.jokerSlot(1).y; local y5 = Layout.jokerSlot(5).y
  T.eq(ShopUI.dropIndex(y1 - 50, 5), 1); T.eq(ShopUI.dropIndex(y5 + 50, 5), 5); T.eq(ShopUI.dropIndex(Layout.jokerSlot(3).y, 5), 3)
end)
T.it("il rilascio non supera il numero di jolly posseduti", function()
  T.eq(ShopUI.dropIndex(Layout.jokerSlot(5).y, 3), 3); T.eq(ShopUI.dropIndex(Layout.jokerSlot(2).y + 20, 3), 2)
end)
T.it("il pulsante Vendi si raggiunge spostando il mouse dal jolly, un pixel alla volta", function()
  local s, r = shopWith({"avido"})
  local slot = Layout.jokerSlot(1); local x, y = slot.x, slot.y
  s:pointer(x, y); s:update(1 / 60); T.ok(s.sellButton.visible)
  local target = s.sellButton.x + s.sellButton.w / 2
  while x > target do x = x - 1; s:pointer(x, y); s:update(1 / 60) end
  T.ok(s.sellButton.visible); s:press(x, y); T.eq(#r.jokers, 0)
  done()
end)
T.it("Rimescola e +1 vita premuti due volte di fila valgono una volta sola", function()
  local s, r = shopWith({}, 40); s:update(1)
  s:press(center(s.rerollButton)); s:update(0.1); s:press(center(s.rerollButton)); T.eq(r.shop.rerolls, 1)
  s:update(1); s:press(center(s.rerollButton)); T.eq(r.shop.rerolls, 2)
  s:update(1); r.lives = 2
  s:press(center(s.lifeButton)); s:update(0.1); s:press(center(s.lifeButton)); T.eq(r.lives, 3)
  done()
end)
T.it("non si compra un'offerta che sta ancora comparendo e non si vende un jolly in volo", function()
  local s, r = shopWith({}, 40); s:update(1)
  s:press(center(s.rerollButton)); s:update(0.02); s:press(center(s.buyButtons[1])); T.eq(#r.jokers, 0)
  s:update(1); s:press(center(s.buyButtons[1])); T.eq(#r.jokers, 1)
  local slot = Layout.jokerSlot(1); s:pointer(slot.x, slot.y); s:update(0.01); T.ok(not s.sellButton.visible)
  done()
end)
T.it("Invio appena entrati nel negozio non lo salta", function()
  local s = shopWith({}); local went = false; s.nextGiro = function() went = true end
  s:key("return"); T.ok(not went); s:update(1); s:key("return"); T.ok(went)
  done()
end)
end)

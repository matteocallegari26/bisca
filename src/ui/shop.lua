-- Negozio tra un giro e l'altro: compra jolly, una vita, rimescola,
-- riordina (trascinando) e vendi i propri jolly.
local P = require("src.gfx.palette")
local W = require("src.ui.widgets")
local Scenes = require("src.ui.scenes")
local Layout = require("src.ui.table.layout")
local Fmt = require("src.core.fmt")
local Config = require("src.core.config")
local Jokers = require("src.core.jokers")
local JokerInfo = require("src.ui.joker_info")
local I18n = require("src.i18n")
local Bosses = require("src.core.bosses")
local Run = require("src.core.run")
local Save = require("src.save")
local Sfx = require("src.audio.sfx")
local Ease = require("src.gfx.tween").ease

local ShopUI = {}

local OFFER_X = {188, 268, 348}
local OFFER_Y = 90
local CARD_S = 1.5            -- i jolly (30×42) nel negozio sono più grandi
local SELL_W = 60

local function snap(v) return math.floor(v * 2 + 0.5) / 2 end
local function clamp01(v) return math.max(0, math.min(1, v)) end

local function tween(obj, dur, target, ease, onDone)
  if G.tween then return G.tween:to(obj, dur, target, ease, onDone) end
  for k, v in pairs(target) do obj[k] = v end
  if onDone then onDone() end
end

-- In quale posto della colonna si rilascia un jolly trascinato all'altezza y.
function ShopUI.dropIndex(y, n)
  local y1 = Layout.jokerSlot(1).y
  local step = Layout.jokerSlot(2).y - y1
  local i = math.floor((y - y1) / step + 0.5) + 1
  return math.max(1, math.min(math.max(1, n), i))
end

local function drawJokerImg(id, x, y, s, r, alpha)
  local lg = love.graphics
  local img = G.sprites.joker[id]
  local ox, oy = img:getWidth() / 2, img:getHeight() / 2
  s, r, alpha = s or 1, r or 0, alpha or 1
  lg.setColor(0, 0, 0, 0.35 * alpha)
  lg.draw(img, snap(x + 1.5 * s), snap(y + 2.5 * s), r, s, s, ox, oy)
  lg.setColor(1, 1, 1, alpha)
  lg.draw(img, snap(x), snap(y), r, s, s, ox, oy)
  lg.setColor(1, 1, 1, 1)
end

---------------------------------------------------------------- stato

function ShopUI:enter(params)
  self.run = params.run
  local run = self.run
  if G.display then G.display.setTheme("shop") end
  if not run.shop then run:openShop() end
  self.t = 0
  self.mouse = {x = -100, y = -100}
  self.timers = {}
  self.drag = nil
  self.sellIndex = nil
  self.flying = nil
  self.coinPulse = {v = 0}
  self.lifeLock = 0
  self.offerVis = {}
  for i = 1, Config.shopOffers do self.offerVis[i] = {pop = 0, hk = 0, ready = false} end
  self:popOffers(0.08)
  self.jokerVis = {}
  for i, inst in ipairs(run.jokers) do self.jokerVis[inst] = {y = Layout.jokerSlot(i).y} end
  self.nextBoss = run:isBossGiro(run.giro + 1) and run:peekBoss() or nil
  self:buildButtons()
  self:save()
end

function ShopUI:after(t, fn)
  self.timers[#self.timers + 1] = {t = t, fn = fn}
end

function ShopUI:save()
  Save.write("run", self.run:serialize())
end

function ShopUI:buildButtons()
  self.buyButtons = {}
  for i = 1, Config.shopOffers do
    self.buyButtons[i] = W.button{x = OFFER_X[i] - 24, y = 148, w = 48, h = 14, label = "", style = "primary",
      onClick = function() self:buy(i) end}
  end
  self.lifeButton = W.button{x = 150, y = 176, w = 88, h = 16, label = "", style = "secondary",
    onClick = function() self:buyLife() end}
  self.rerollButton = W.button{x = 246, y = 176, w = 88, h = 16, label = "", style = "secondary",
    onClick = function() self:reroll() end}
  self.nextButton = W.button{x = 204, y = 240, w = 128, h = 18, tkey = "shop.next", style = "primary",
    onClick = function() self:nextGiro() end}
  self.sellButton = W.button{x = 0, y = 0, w = SELL_W, h = 14, label = "", style = "danger", visible = false,
    onClick = function() if self.sellIndex then self:sell(self.sellIndex) end end}
  self:refresh()
end

-- Etichette e pulsanti attivi secondo monete e posti.
function ShopUI:refresh()
  local run, shop = self.run, self.run.shop
  local full = #run.jokers >= Config.maxJokers
  for i, b in ipairs(self.buyButtons) do
    local id = shop.offers[i]
    b.visible = id and true or false
    b.enabled = id and not full and run.coins >= Run.jokerPrice(id) and not self.flying and self.offerVis[i].ready
    b.label = I18n.t((id and full) and "shop.full" or "shop.buy")
  end
  self.lifeButton.label = I18n.t("shop.life", {price = shop.lifePrice})
  self.lifeButton.enabled = run.coins >= shop.lifePrice and run.lives < Config.maxLives
  self.rerollButton.label = I18n.t("shop.reroll", {price = shop.rerollCost})
  self.rerollButton.enabled = run.coins >= shop.rerollCost
  local si = self.sellIndex
  self.sellButton.visible = si ~= nil and run.jokers[si] ~= nil and not self.drag
  if self.sellButton.visible then
    local s = Layout.jokerSlot(si)
    self.sellButton.x, self.sellButton.y = s.x - 15 - SELL_W, s.y - 7
    self.sellButton.label = I18n.t("shop.sell", {price = run:sellPrice(si)})
  end
end

function ShopUI:allButtons()
  local list = {}
  for _, b in ipairs(self.buyButtons) do list[#list + 1] = b end
  list[#list + 1] = self.lifeButton
  list[#list + 1] = self.rerollButton
  list[#list + 1] = self.nextButton
  list[#list + 1] = self.sellButton
  return list
end

---------------------------------------------------------------- azioni

function ShopUI:spend(amount)
  if G.fx then G.fx:popText("-" .. amount .. " ¤", 52, 40, P.gold, {dur = 0.8}) end
  self.coinPulse.v = 1
  tween(self.coinPulse, 0.3, {v = 0}, "quadOut")
end

-- Le offerte sono tutte al loro posto (non stanno comparendo dopo un Rimescola).
function ShopUI:offersReady()
  for _, v in ipairs(self.offerVis) do
    if not v.ready then return false end
  end
  return true
end

-- Fa comparire le offerte una dopo l'altra; si possono comprare solo a fine animazione.
function ShopUI:popOffers(delay)
  for i, v in ipairs(self.offerVis) do
    v.pop, v.ready = 0, false
    self:after(delay + i * 0.06, function()
      tween(v, 0.3, {pop = 1}, "backOut", function() v.ready = true end)
    end)
  end
end

function ShopUI:buy(i)
  local run = self.run
  local id = run.shop.offers[i]
  if not id or self.flying or not self.offerVis[i].ready then return end
  local price = Run.jokerPrice(id)
  if not run:buyOffer(i) then return end
  local inst = run.jokers[#run.jokers]
  local slot = Layout.jokerSlot(#run.jokers)
  self.jokerVis[inst] = {y = slot.y, hidden = true}
  self.flying = {id = id, inst = inst, t = 0, dur = 0.4, x0 = OFFER_X[i], y0 = OFFER_Y, x1 = slot.x, y1 = slot.y}
  Sfx.play("buy")
  self:spend(price)
  if G.fx then G.fx:burst(OFFER_X[i], OFFER_Y, "spark", 14) end
  self:save()
end

-- Un doppio clic su +1 vita o Rimescola vale un clic solo.
local REPEAT_LOCK = 0.3

function ShopUI:buyLife()
  if self.lifeLock > 0 then return end
  local price = self.run.shop.lifePrice
  if not self.run:buyLife() then return end
  self.lifeLock = REPEAT_LOCK
  Sfx.play("buy")
  self:spend(price)
  if G.fx then G.fx:popText("+1 ♥", 52, 72, P.red, {dur = 0.9}) end
  self:save()
end

function ShopUI:reroll()
  if not self:offersReady() then return end
  local price = self.run.shop.rerollCost
  if not self.run:reroll() then return end
  Sfx.play("deal")
  self:spend(price)
  self:popOffers(0)
  self:save()
end

function ShopUI:sell(i)
  local run = self.run
  local inst = run.jokers[i]
  if not inst then return end
  local price = run:sellPrice(i)
  local s = Layout.jokerSlot(i)
  if not run:sellJoker(i) then return end
  self.jokerVis[inst] = nil
  self.sellIndex = nil
  Sfx.play("coin")
  if G.fx then
    G.fx:popText("+" .. price .. " ¤", s.x - 30, s.y, P.gold)
    G.fx:burst(s.x, s.y, "coin", 10)
  end
  self.coinPulse.v = 1
  tween(self.coinPulse, 0.3, {v = 0}, "quadOut")
  self:save()
end

function ShopUI:nextGiro()
  -- il negozio resta in piedi durante la tendina; lo chiude Run:startGiro
  Scenes.go("table", {run = self.run})
end

---------------------------------------------------------------- aggiornamento

-- Ordine mostrato della colonna: durante il trascinamento gli altri jolly
-- lasciano il posto dove cadrà quello trascinato.
function ShopUI:columnOrder()
  local run = self.run
  if not self.drag then return run.jokers end
  local order = {}
  for _, inst in ipairs(run.jokers) do
    if inst ~= self.drag.inst then order[#order + 1] = inst end
  end
  table.insert(order, ShopUI.dropIndex(self.mouse.y, #run.jokers), self.drag.inst)
  return order
end

function ShopUI:jokerAt(x, y)
  for i, inst in ipairs(self.run.jokers) do
    local s = Layout.jokerSlot(i)
    local v = self.jokerVis[inst]
    local vy = v and v.y or s.y
    -- un jolly ancora in volo dall'offerta non si prende né si vende
    if not (v and v.hidden) and math.abs(x - s.x) <= 15 and math.abs(y - vy) <= 21 then return i, inst end
  end
end

-- Zona che tiene aperto Vendi: il jolly, il pulsante accanto e lo spazio tra i due.
function ShopUI:inSellZone(i, x, y)
  local s = Layout.jokerSlot(i)
  return x >= s.x - 15 - SELL_W - 2 and x <= s.x + 15 and math.abs(y - s.y) <= 21
end

function ShopUI:update(dt)
  self.t = self.t + dt
  self.lifeLock = math.max(0, self.lifeLock - dt)
  local i = 1
  while i <= #self.timers do
    local tm = self.timers[i]
    tm.t = tm.t - dt
    if tm.t <= 0 then table.remove(self.timers, i); tm.fn() else i = i + 1 end
  end
  local fl = self.flying
  if fl then
    fl.t = fl.t + dt
    if fl.t >= fl.dur then
      local v = self.jokerVis[fl.inst]
      if v then v.hidden = false end
      local b = {v = 1}
      fl.bounce = b
      self.flying = nil
      if G.fx then G.fx:burst(fl.x1, fl.y1, "spark", 8) end
    end
  end
  -- posizioni della colonna
  local k = math.min(1, dt * 14)
  for idx, inst in ipairs(self:columnOrder()) do
    local v = self.jokerVis[inst]
    if not v then v = {y = Layout.jokerSlot(idx).y}; self.jokerVis[inst] = v end
    v.y = v.y + (Layout.jokerSlot(idx).y - v.y) * k
  end
  -- Vendi resta visibile finché il mouse è sul jolly o sul pulsante
  local mx, my = self.mouse.x, self.mouse.y
  local ji = self:jokerAt(mx, my)
  if ji then
    self.sellIndex = ji
  elseif self.sellIndex and not self:inSellZone(self.sellIndex, mx, my) then
    self.sellIndex = nil
  end
  -- carte offerte: si sollevano al passaggio del mouse
  for idx, v in ipairs(self.offerVis) do
    local hov = self.run.shop.offers[idx] and math.abs(mx - OFFER_X[idx]) <= 23 and math.abs(my - OFFER_Y) <= 32
    v.hk = v.hk + ((hov and 1 or 0) - v.hk) * k
    v.hover = hov
  end
  self:refresh()
  W.updateButtons(self:allButtons(), mx, my)
end

---------------------------------------------------------------- disegno

function ShopUI:drawInfo()
  local F, S, run = G.fonts, G.sprites, self.run
  local lg = love.graphics
  W.panel(4, 4, 96, 262, "dark")
  W.text(I18n.t("shop.coins"), 12, 12, {font = F.small, color = P.textDim})
  local k = 1 + self.coinPulse.v * 0.3
  lg.push()
  lg.translate(14, 30); lg.scale(k, k)
  lg.setColor(1, 1, 1, 1)
  lg.draw(S.coin, -2, -4)
  W.text(Fmt.int(run.coins), 14, -9, {font = F.big, color = P.gold})
  lg.pop()
  W.text(I18n.t("shop.lives"), 12, 48, {font = F.small, color = P.textDim})
  local slots = math.max(5, run.lives)
  for i = 1, slots do
    local col, row = (i - 1) % 5, math.floor((i - 1) / 5)
    lg.draw(i <= run.lives and S.heart or S.heartEmpty, 12 + col * 11, 58 + row * 10)
  end
  local y = 58 + math.ceil(slots / 5) * 10 + 8
  W.text(I18n.t("shop.score"), 12, y, {font = F.small, color = P.textDim})
  W.text(Fmt.int(run.score), 92, y + 10, {font = F.big, color = P.gold, align = "right"})
  y = y + 30
  W.text(I18n.t("shop.giro"), 12, y, {font = F.small, color = P.textDim})
  W.text(tostring(run.giro), 92, y, {font = F.small, color = P.white, align = "right"})
  W.text(I18n.t("shop.bots"), 12, y + 11, {font = F.small, color = P.textDim})
  W.text(tostring(run.nBots), 92, y + 11, {font = F.small, color = P.white, align = "right"})
  W.text(I18n.t("shop.jokers"), 12, y + 22, {font = F.small, color = P.textDim})
  W.text(#run.jokers .. "/" .. Config.maxJokers, 92, y + 22, {font = F.small, color = P.white, align = "right"})
end

function ShopUI:drawOffers()
  local F, run = G.fonts, self.run
  local lg = love.graphics
  for i = 1, Config.shopOffers do
    local x, id, v = OFFER_X[i], run.shop.offers[i], self.offerVis[i]
    if id and not (self.flying and self.flying.id == id) then
      local def = Jokers.byId[id]
      local rc = P.rarity[def.rarity] or P.rarity.comune
      local pop = clamp01(v.pop) > 0 and v.pop or 0
      if pop > 0.01 then
        local bob = math.sin(self.t * 1.6 + i * 1.7) * 1.2
        local y = OFFER_Y + bob - v.hk * 4
        -- cartellino del prezzo
        lg.push()
        lg.translate(x, y); lg.scale(pop, pop); lg.translate(-x, -y)
        local price = "¤" .. Run.jokerPrice(id)
        local pw = F.small:getWidth(price) + 10
        lg.setColor(P.ink); W.roundRect(math.floor(x - pw / 2), math.floor(y - 45), pw, 11)
        lg.setColor(P.gold); lg.rectangle("fill", math.floor(x - pw / 2) + 1, math.floor(y - 44), pw - 2, 9)
        W.text(price, x, math.floor(y - 44), {font = F.small, color = P.ink, align = "center", shadow = false})
        drawJokerImg(id, x, y, CARD_S * (1 + v.hk * 0.05), math.sin(self.t * 1.1 + i) * 0.02 + v.hk * 0.03)
        lg.pop()
        W.text(Jokers.name(id), x, 125, {font = F.small, color = P.cream, align = "center", alpha = clamp01(pop)})
        W.text(Jokers.rarityName(id), x, 135, {font = F.small, color = rc.light or rc.main, align = "center", alpha = clamp01(pop)})
      end
    elseif not id then
      lg.setColor(1, 1, 1, 0.07)
      W.roundRect(x - 22, OFFER_Y - 31, 45, 63)
      W.text(I18n.t("shop.soldOut"), x, OFFER_Y - 3, {font = F.small, color = P.textDim, align = "center"})
    end
  end
end

function ShopUI:drawColumn()
  local lg = love.graphics
  for i = 1, Config.maxJokers do
    if not self.run.jokers[i] then
      local s = Layout.jokerSlot(i)
      lg.setColor(1, 1, 1, 0.08)
      W.roundRect(s.x - 15, s.y - 21, 30, 42)
      lg.setColor(1, 1, 1, 1)
    end
  end
  for idx, inst in ipairs(self:columnOrder()) do
    local v = self.jokerVis[inst]
    if v and not v.hidden and inst ~= (self.drag and self.drag.inst) then
      local s = Layout.jokerSlot(idx)
      local hov = self.sellIndex and self.run.jokers[self.sellIndex] == inst
      drawJokerImg(inst.id, s.x - (hov and 2 or 0), v.y + math.sin(self.t * 1.8 + idx * 1.3), 1 + (hov and 0.06 or 0),
        math.sin(self.t * 1.2 + idx) * 0.02)
    end
  end
  local fl = self.flying
  if fl then
    local k = Ease.quadOut(clamp01(fl.t / fl.dur))
    local x = fl.x0 + (fl.x1 - fl.x0) * k
    local y = fl.y0 + (fl.y1 - fl.y0) * k - math.sin(math.pi * k) * 30
    drawJokerImg(fl.id, x, y, CARD_S + (1 - CARD_S) * k, (1 - k) * 0.6)
  end
  if self.drag then
    local d = self.drag
    drawJokerImg(d.inst.id, Layout.jokerSlot(1).x - 2, self.mouse.y + d.dy, 1.12, math.sin(self.t * 9) * 0.05)
  end
end

function ShopUI:drawBossNotice()
  local b = self.nextBoss
  if not b then return end
  local F = G.fonts
  local x, y, w = 110, 200, 316
  local text = I18n.t("shop.nextBoss", {name = Bosses.name(b.id), desc = Bosses.desc(b.id)})
  local _, lines = F.small:getWrap(text, w - 12)
  local h = #lines * (F.small:getHeight() + 1) + 8
  W.panel(x, y, w, h, "boss")
  W.text(text, x + 6, y + 4, {font = F.small, color = P.cream, width = w - 12, align = "center"})
end

function ShopUI:drawTooltip()
  if self.drag then return end
  local mx, my = self.mouse.x, self.mouse.y
  local id
  for i, v in ipairs(self.offerVis) do
    if v.hover then id = self.run.shop.offers[i] end
  end
  if id then
    W.tooltip(Jokers.name(id) .. "\n" .. Jokers.desc(id), mx, my, {width = 130})
    return
  end
  -- jolly posseduto: anche il contatore (nel negozio nessun boss è attivo)
  local ji, inst = self:jokerAt(mx, my)
  if inst then W.tooltip(JokerInfo.text(inst, ji, nil), mx, my, {width = 130}) end
end

function ShopUI:draw()
  local F = G.fonts
  self:drawInfo()
  local wave = math.sin(self.t * 2) * 1.5
  W.text(I18n.t("shop.title"), 268, 10 + wave, {font = F.big, color = P.gold, align = "center"})
  W.text(I18n.t("shop.subtitle", {n = self.run.giro}), 268, 26, {font = F.small, color = P.textDim, align = "center"})
  self:drawOffers()
  self:drawBossNotice()
  self:drawColumn()
  W.drawButtons(self:allButtons())
  self:drawTooltip()
end

---------------------------------------------------------------- input

function ShopUI:pointer(x, y)
  self.mouse.x, self.mouse.y = x, y
  if self.drag and math.abs(y - self.drag.y0) > 2 then self.drag.moved = true end
end

function ShopUI:press(x, y)
  self.mouse.x, self.mouse.y = x, y
  if W.pressButtons(self:allButtons(), x, y) then return end
  local i, inst = self:jokerAt(x, y)
  if i and not self.flying then
    local v = self.jokerVis[inst]
    self.drag = {inst = inst, from = i, y0 = y, dy = (v and v.y or Layout.jokerSlot(i).y) - y}
    Sfx.play("click")
  end
end

function ShopUI:release(x, y)
  local d = self.drag
  if not d then return end
  self.drag = nil
  local to = ShopUI.dropIndex(y, #self.run.jokers)
  if d.moved and to ~= d.from then
    self.run:moveJoker(d.from, to)
    Sfx.play("deal")
    self:save()
  end
end

function ShopUI:key(k)
  if k == "escape" then
    Scenes.push("pause", {onAbandon = function() Scenes.go("gameOver", {run = self.run, abandoned = true}) end})
  elseif k == "return" and self.t >= 0.6 then
    -- appena entrati Invio non vale: chi lo ha premuto per chiudere la fine
    -- del giro non deve saltare il negozio per sbaglio
    self:nextGiro()
  end
end

return ShopUI

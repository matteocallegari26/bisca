-- Fine giro: le monete guadagnate si contano una voce alla volta,
-- poi l'eventuale nuovo bot si siede al tavolo.
local P = require("src.gfx.palette")
local W = require("src.ui.widgets")
local Scenes = require("src.ui.scenes")
local I18n = require("src.i18n")
local Bosses = require("src.core.bosses")
local Fmt = require("src.core.fmt")
local Config = require("src.core.config")
local Sfx = require("src.audio.sfx")

local GiroEnd = {}

local PX, PY, PW = 140, 34, 256
local ROW_Y, ROW_H = PY + 40, 16
local STEP = 0.42

local function tween(obj, dur, target, ease, onDone)
  if G.tween then return G.tween:to(obj, dur, target, ease, onDone) end
  for k, v in pairs(target) do obj[k] = v end
  if onDone then onDone() end
end

function GiroEnd:enter(params)
  self.run, self.b = params.run, params.breakdown
  local b = self.b
  self.t = 0
  self.timers = {}
  self.rows = {
    {tkey = "giroEnd.base", value = b.base},
    {tkey = "giroEnd.hits", value = b.hits},
    {tkey = "giroEnd.interest", tvars = {n = Config.interestPer}, value = b.interest},
  }
  if (b.boss or 0) > 0 then self.rows[#self.rows + 1] = {tkey = "giroEnd.boss", value = b.boss} end
  for _, r in ipairs(self.rows) do r.pop, r.count, r.shown = 0, 0, false end
  self.coins = {v = self.run.coins - b.total}
  self.total = {pop = 0}
  self.bot = {pop = 0}
  self.finished = false
  self.continueButton = W.button{x = 218, y = 222, w = 100, h = 18, tkey = "giroEnd.continue", style = "primary",
    visible = false, onClick = function() self:toShop() end}
  self.mouse = {x = -100, y = -100}
  for i in ipairs(self.rows) do
    self:after(0.35 + (i - 1) * STEP, function() self:revealRow(i) end)
  end
  self:after(0.35 + #self.rows * STEP, function() self:revealTotal() end)
end

function GiroEnd:after(t, fn)
  self.timers[#self.timers + 1] = {t = t, fn = fn}
end

function GiroEnd:rowPos(i)
  return PY + 40 + (i - 1) * ROW_H
end

function GiroEnd:revealRow(i)
  local r = self.rows[i]
  if r.shown then return end
  r.shown = true
  tween(r, 0.25, {pop = 1}, "backOut")
  tween(r, 0.3, {count = r.value}, "quadOut")
  tween(self.coins, 0.3, {v = self.coins.v + r.value}, "quadOut")
  if r.value > 0 then
    Sfx.play("coin", 0.9 + i * 0.08)
    if G.fx then G.fx:burst(PX + PW - 26, self:rowPos(i) + 5, "coin", 4 + math.min(10, r.value * 2)) end
  else
    Sfx.play("click")
  end
end

function GiroEnd:revealTotal()
  if self.finished then return end
  self.finished = true
  for i in ipairs(self.rows) do self:revealRow(i) end
  tween(self.total, 0.35, {pop = 1}, "elasticOut")
  tween(self.coins, 0.3, {v = self.run.coins}, "quadOut")
  Sfx.play("buy")
  if G.fx then G.fx:shake(1.5, 0.2) end
  if self.b.newBot then
    self:after(0.35, function()
      tween(self.bot, 0.45, {pop = 1}, "backOut")
      Sfx.play("deal")
    end)
  end
  self:after(self.b.newBot and 0.6 or 0.25, function() self.continueButton.visible = true end)
end

function GiroEnd:toShop()
  Scenes.go("shop", {run = self.run})
end

function GiroEnd:update(dt)
  self.t = self.t + dt
  local i = 1
  while i <= #self.timers do
    local tm = self.timers[i]
    tm.t = tm.t - dt
    if tm.t <= 0 then table.remove(self.timers, i); tm.fn() else i = i + 1 end
  end
  W.updateButtons({self.continueButton}, self.mouse.x, self.mouse.y)
end

function GiroEnd:draw()
  local F, S = G.fonts, G.sprites
  local lg = love.graphics
  local rowsH = #self.rows * ROW_H
  local h = 40 + rowsH + 34 + (self.b.newBot and 40 or 0) + 8
  W.panel(PX, PY, PW, h, self.run.boss and "boss" or "dark")
  local title = self.run.boss and I18n.t("giroEnd.bossTitle") or I18n.t("giroEnd.title", {n = self.run.giro})
  local wave = math.sin(self.t * 2.4) * 1.5
  W.text(title, PX + PW / 2, PY + 8 + wave, {font = F.big, color = P.gold, align = "center"})
  if self.run.boss then
    W.text(I18n.t("giroEnd.subtitle", {n = self.run.giro, boss = Bosses.name(self.run.boss.id)}), PX + PW / 2, PY + 24,
      {font = F.small, color = P.pinkLight, align = "center"})
  end
  for i, r in ipairs(self.rows) do
    if r.pop > 0.01 then
      local y = self:rowPos(i)
      local dx = (1 - math.min(1, r.pop)) * -20
      W.text(I18n.t(r.tkey, r.tvars), PX + 14 + dx, y + 2, {font = F.small, color = P.cream, alpha = math.min(1, r.pop)})
      W.text("+" .. Fmt.int(r.count + 0.5) .. " ¤", PX + PW - 14, y, {font = F.big,
        color = r.value > 0 and P.gold or P.textDim, align = "right", alpha = math.min(1, r.pop)})
    end
  end
  local ty = PY + 40 + rowsH + 6
  lg.setColor(P.ink[1], P.ink[2], P.ink[3], 0.6)
  lg.rectangle("fill", PX + 10, ty - 3, PW - 20, 1)
  if self.total.pop > 0.01 then
    local k = self.total.pop
    lg.push()
    lg.translate(PX + PW / 2, ty + 10); lg.scale(k, k)
    W.text(I18n.t("giroEnd.total", {n = Fmt.int(self.b.total)}), 0, -7, {font = F.big, color = P.gold, align = "center"})
    lg.pop()
  end
  -- monete in cassa
  lg.setColor(1, 1, 1, 1)
  lg.draw(S.coin, PX + PW / 2 - 24, ty + 22)
  W.text(Fmt.int(self.coins.v + 0.5), PX + PW / 2 - 10, ty + 20, {font = F.big, color = P.white})
  -- il nuovo bot
  if self.b.newBot and self.bot.pop > 0.01 then
    local k = self.bot.pop
    local by = ty + 52
    local bx = PX + 40
    lg.push()
    lg.translate(bx, by); lg.scale(k, k)
    lg.setColor(P.ink); W.roundRect(-14, -14, 28, 28)
    lg.setColor(P.panel); lg.rectangle("fill", -13, -13, 26, 26)
    lg.setColor(1, 1, 1, 1)
    lg.draw(S.bot[self.run.nBots], -12, -12)
    lg.pop()
    W.text(I18n.t("giroEnd.newBot"), bx + 24, by - 10, {font = F.small, color = P.textDim, alpha = math.min(1, k)})
    W.text(self.b.newBotName or "", bx + 24, by - 1, {font = F.big, color = P.cream, alpha = math.min(1, k)})
  end
  W.drawButton(self.continueButton)
end

function GiroEnd:pointer(x, y)
  self.mouse.x, self.mouse.y = x, y
end

-- Un clic durante il conteggio lo porta alla fine.
function GiroEnd:press(x, y)
  if not self.finished then
    self.timers = {}
    self:revealTotal()
    return
  end
  W.pressButtons({self.continueButton}, x, y)
end

function GiroEnd:key(k)
  if k == "return" or k == "space" then
    if not self.finished then self.timers = {}; self:revealTotal() else self:toShop() end
  end
end

return GiroEnd

-- Inizio e fine giro al tavolo: "GIRO N" che cade con un rimbalzo, il
-- cartello del boss e il passaggio alla scena di fine giro.
local P = require("src.gfx.palette")
local W = require("src.ui.widgets")
local Sfx = require("src.audio.sfx")
local I18n = require("src.i18n")
local Bosses = require("src.core.bosses")

local function tween(obj, dur, target, ease, onDone)
  if G.tween then return G.tween:to(obj, dur, target, ease, onDone) end
  for k, v in pairs(target) do obj[k] = v end
  if onDone then onDone() end
end

return function(Table)

function Table:on_giroStart(ev, done)
  self:syncBots()      -- al posto degli eliminati si è seduto qualcuno
  local spd = self:speed()
  G.display.setTheme(ev.boss and "boss_" .. ev.boss.id or "normal")
  local intro = {giro = ev.giro, boss = ev.boss, drop = 0, sign = 0, alpha = 1, t = 0, done = done}
  self.intro = intro
  tween(intro, 0.7 / spd, {drop = 1}, "bounceOut")
  Sfx.play("trick")
  local hold = 1.2
  if ev.boss then
    hold = 2.8
    self:after(0.5 / spd, function()
      if self.intro ~= intro or intro.closing then return end
      Sfx.play("boss")
      tween(intro, 0.6 / spd, {sign = 1}, "elasticOut")
      if G.fx then G.fx:shake(3, 0.35) end
    end)
  end
  self:after(hold / spd, function() self:endIntro(intro) end)
end

function Table:endIntro(intro)
  intro = intro or self.intro
  if not intro or intro.closing then return end
  intro.closing = true
  tween(intro, 0.2, {alpha = 0}, "quadOut", function()
    if self.intro == intro then self.intro = nil end
  end)
  intro.done()
end

-- Un clic salta l'introduzione (dopo un attimo, per non saltarla per sbaglio).
function Table:skipIntro()
  local it = self.intro
  if it and not it.closing and it.t > 0.35 then
    self:endIntro(it)
    return true
  end
  return it ~= nil and not it.closing
end

function Table:on_giroEnd(ev, done)
  self:after(0.5 / self:speed(), done)
end

function Table:updateIntro(dt)
  if self.intro then self.intro.t = self.intro.t + dt end
end

function Table:drawIntro()
  local it = self.intro
  if not it then return end
  local F, lg = G.fonts, love.graphics
  local a = it.alpha
  lg.setColor(P.black[1], P.black[2], P.black[3], 0.35 * a)
  lg.rectangle("fill", 100, 0, 380, 270)
  -- GIRO N
  local ty = it.boss and 66 or 104
  local y = -30 + (ty + 30) * it.drop
  lg.push()
  lg.translate(268, y); lg.scale(2, 2)
  W.text(I18n.t("intro.giro", {n = it.giro}), 0, -7, {font = F.big, color = P.gold, align = "center", alpha = a})
  lg.pop()
  if not it.boss then
    W.text(I18n.t("intro.manos"), 268, y + 20, {font = F.small, color = P.cream, align = "center", alpha = a * it.drop})
    lg.setColor(1, 1, 1, 1)
    return
  end
  -- cartello del boss
  local k = it.sign
  if k > 0.01 then
    local b = it.boss
    local w, h = 250, 88
    local cx, cy = 268, 140
    lg.push()
    lg.translate(cx, cy); lg.scale(k, k); lg.rotate((1 - math.min(1, k)) * 0.2 + math.sin(it.t * 2) * 0.01)
    lg.translate(-cx, -cy)
    lg.setColor(1, 1, 1, a)
    W.panel(cx - w / 2, cy - h / 2, w, h, "boss")
    W.text(I18n.t("table.boss"), cx, cy - h / 2 + 6, {font = F.small, color = P.pink, align = "center", alpha = a})
    lg.push()
    lg.translate(cx, cy - 18); lg.scale(1.5, 1.5)
    W.text(Bosses.name(b.id), 0, -7, {font = F.big, color = P.white, align = "center", alpha = a})
    lg.pop()
    W.text(Bosses.desc(b.id), cx - w / 2 + 12, cy + 2, {font = F.small, color = P.cream, width = w - 24, align = "center", alpha = a})
    lg.pop()
  end
  lg.setColor(1, 1, 1, 1)
end

-- Tooltip sul riquadro del boss nel pannello di sinistra.
function Table:bossTooltip()
  local b = self.run.boss
  if not b then return false end
  local L = self:panelLayout()
  local mx, my = self.mouse.x, self.mouse.y
  if mx >= L.x and mx < L.x + L.w and my >= L.boss and my < L.boss + L.bossH then
    W.tooltip(Bosses.name(b.id) .. "\n" .. Bosses.desc(b.id), mx, my, {width = 140})
    return true
  end
  return false
end

end

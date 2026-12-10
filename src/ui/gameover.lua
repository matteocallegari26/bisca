-- Fine partita: il punteggio si conta fino al totale, poi giro, sorsi e
-- seme. Il record si aggiorna (anche quando si abbandona) e la partita
-- salvata si cancella.
local P = require("src.gfx.palette")
local W = require("src.ui.widgets")
local Scenes = require("src.ui.scenes")
local I18n = require("src.i18n")
local Fmt = require("src.core.fmt")
local Record = require("src.core.record")
local Save = require("src.save")
local Sfx = require("src.audio.sfx")

local GameOver = {}

local PX, PY, PW, PH = 130, 30, 220, 204

local function tween(obj, dur, target, ease, onDone)
  if G.tween then return G.tween:to(obj, dur, target, ease, onDone) end
  for k, v in pairs(target) do obj[k] = v end
  if onDone then onDone() end
end

function GameOver:enter(params)
  local run = params.run
  self.run = run
  self.abandoned = params.abandoned or false
  self.tourHold = nil
  if G.display then G.display.setTheme("title") end
  local rec, isNew = Record.apply(Record.sanitize(Save.read("record")), run)
  self.record, self.isNew = rec, isNew and (run.score or 0) > 0
  Save.write("record", rec)
  Save.remove("run")
  self.t = 0
  self.mouse = {x = -100, y = -100}
  self.score = {v = 0, done = false}
  self.rows = {pop = 0}
  self.banner = {pop = 0}
  self.sparkT = 0
  self.lastTick = 0
  local dur = math.min(1.6, 0.5 + #tostring(math.floor(run.score or 0)) * 0.18)
  tween(self.score, dur, {v = run.score or 0}, "quadOut", function() self:countDone() end)
  Sfx.play(self.abandoned and "click" or "life")
  self.buttons = {
    W.button{x = PX + 14, y = PY + PH - 26, w = 90, h = 18, tkey = "gameOver.again", style = "primary", visible = false,
      onClick = function() if G.startGame then G.startGame(false) end end},
    W.button{x = PX + PW - 104, y = PY + PH - 26, w = 90, h = 18, tkey = "gameOver.menu", style = "secondary", visible = false,
      onClick = function() Scenes.go("title") end},
  }
end

-- Fine del conteggio: righe, eventuale record e pulsanti (una volta sola).
function GameOver:countDone()
  if self.score.done then return end
  self.score.done = true
  self.score.v = self.run.score or 0
  Sfx.play("coin")
  tween(self.rows, 0.3, {pop = 1}, "backOut")
  if self.isNew then
    tween(self.banner, 0.5, {pop = 1}, "elasticOut")
    Sfx.play("buy")
    if G.fx then G.fx:shake(3, 0.3) end
  end
  for _, b in ipairs(self.buttons) do b.visible = true end
end

function GameOver:update(dt)
  self.t = self.t + dt
  -- il contatore "ticchetta" mentre sale
  if not self.score.done and self.t - self.lastTick > 0.07 then
    self.lastTick = self.t
    Sfx.play("tick")
  end
  if self.isNew and self.banner.pop > 0.5 and G.fx then
    self.sparkT = self.sparkT - dt
    if self.sparkT <= 0 then
      self.sparkT = 0.35
      G.fx:burst(PX + 30 + love.math.random() * (PW - 60), PY + 96, "coin", 6)
    end
  end
  W.updateButtons(self.buttons, self.mouse.x, self.mouse.y)
end

function GameOver:draw()
  local F, S, run = G.fonts, G.sprites, self.run
  local lg = love.graphics
  W.panel(PX, PY, PW, PH, "dark")
  local title = I18n.t(self.abandoned and "gameOver.abandoned" or "gameOver.title")
  local wave = math.sin(self.t * 2) * 1.5
  W.text(title, PX + PW / 2, PY + 10 + wave, {font = F.big, color = self.abandoned and P.cream or P.red, align = "center"})
  -- cuori vuoti
  for i = 1, 5 do
    lg.setColor(1, 1, 1, 0.9)
    lg.draw(S.heartEmpty, PX + PW / 2 - 27 + (i - 1) * 11, PY + 28)
  end
  lg.setColor(1, 1, 1, 1)
  W.text(I18n.t("gameOver.score"), PX + PW / 2, PY + 44, {font = F.small, color = P.textDim, align = "center"})
  lg.push()
  lg.translate(PX + PW / 2, PY + 66)
  local k = self.score.done and 2 or 1.8
  lg.scale(k, k)
  W.text(Fmt.int(self.score.v + 0.5), 0, -7, {font = F.big, color = P.gold, align = "center"})
  lg.pop()
  -- NUOVO RECORD!
  if self.banner.pop > 0.01 then
    local b = self.banner.pop
    local blink = (math.floor(self.t * 4) % 2 == 0) and P.gold or P.white
    lg.push()
    lg.translate(PX + PW / 2, PY + 92); lg.scale(b, b); lg.rotate(math.sin(self.t * 3) * 0.04)
    lg.setColor(0, 0, 0, 0.4); W.roundRect(-57, -7, 116, 18, 4)
    lg.setColor(P.ink); W.roundRect(-58, -9, 116, 18, 4)
    lg.setColor(P.shade(P.mult, 0.6)); W.roundRect(-57.25, -8.25, 114.5, 16.5, 3.5)
    lg.setColor(P.mult); W.roundRect(-57.25, -8.25, 114.5, 15, 3.5)
    W.text(I18n.t("gameOver.newRecord"), 0, W.textY(F.big, -8, 16), {font = F.big, color = blink, align = "center"})
    lg.pop()
  elseif self.score.done then
    W.text(I18n.t("gameOver.record", {n = Fmt.int(self.record.bestScore)}), PX + PW / 2, PY + 88,
      {font = F.small, color = P.textDim, align = "center"})
  end
  -- giro, sorsi, seme
  local a = math.min(1, self.rows.pop)
  if a > 0.01 then
    local rows = {
      {I18n.t("gameOver.giro"), Fmt.int(run.giro)},
      {I18n.t("gameOver.sorsi"), Fmt.int(run.sorsi)},
      {I18n.t("gameOver.seed"), tostring(run.seed)},
    }
    for i, r in ipairs(rows) do
      local y = PY + 110 + (i - 1) * 14 + (1 - a) * 6
      W.text(r[1], PX + 18, y, {font = F.small, color = P.cream, alpha = a})
      W.text(r[2], PX + PW - 18, y, {font = F.small, color = P.white, align = "right", alpha = a})
    end
  end
  W.drawButtons(self.buttons)
end

function GameOver:pointer(x, y)
  self.mouse.x, self.mouse.y = x, y
end

-- Un clic durante il conteggio lo completa subito.
function GameOver:press(x, y)
  if not self.score.done then
    if G.tween then G.tween:cancel(self.score) end
    self:countDone()
    return
  end
  W.pressButtons(self.buttons, x, y)
end

function GameOver:key(k)
  if k == "return" and self.score.done then
    if G.startGame then G.startGame(false) end
  elseif k == "escape" and self.score.done then
    Scenes.go("title")
  end
end

return GameOver

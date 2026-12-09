-- Scelta della lingua: al primo avvio (prima del titolo), dal pulsante in
-- basso a destra del titolo e dalle opzioni.
local P = require("src.gfx.palette")
local W = require("src.ui.widgets")
local Scenes = require("src.ui.scenes")
local Sfx = require("src.audio.sfx")
local I18n = require("src.i18n")

local Language = {}

local PX, PY, PW, PH = 150, 48, 180, 168
local BTN_X, BTN_W, BTN_H, BTN_Y, BTN_STEP = 170, 140, 18, 86, 24

-- Prima scena del gioco: senza una lingua salvata si sceglie quella.
function Language.startScene(settings)
  if settings.get("lang") then return "title" end
  return "language"
end

---------------------------------------------------------------- bandiere

local FLAG = {
  green = {0.00, 0.55, 0.27}, white = {0.96, 0.95, 0.92}, red = {0.80, 0.13, 0.20},
  blue = {0.00, 0.20, 0.55}, navy = {0.05, 0.13, 0.42}, black = {0.08, 0.08, 0.10},
  gold = {1.00, 0.80, 0.00}, yellow = {1.00, 0.77, 0.00}, esred = {0.67, 0.08, 0.11},
}

local function band(col, x, y, w, h)
  love.graphics.setColor(col)
  love.graphics.rectangle("fill", x, y, w, h)
end

-- Striscia diagonale da (x, y) a (x + w, y + h), spessa t in orizzontale;
-- flip la riflette (da in alto a destra a in basso a sinistra).
local function diagonal(col, x, y, w, h, t, flip)
  local tv = t * h / w
  love.graphics.setColor(col)
  if not flip then
    love.graphics.polygon("fill", x, y, x + t, y, x + w, y + h - tv, x + w, y + h, x + w - t, y + h, x, y + tv)
  else
    love.graphics.polygon("fill", x + w, y, x + w, y + tv, x + t, y + h, x, y + h, x, y + h - tv, x + w - t, y)
  end
end

-- Bandiera della lingua in un rettangolo w×h con bordo scuro.
function Language.drawFlag(code, x, y, w, h)
  local lg = love.graphics
  lg.setColor(P.ink)
  lg.rectangle("fill", x - 1, y - 1, w + 2, h + 2)
  if code == "it" or code == "fr" then
    local cols = code == "it" and {FLAG.green, FLAG.white, FLAG.red} or {FLAG.blue, FLAG.white, FLAG.red}
    for i = 1, 3 do band(cols[i], x + (i - 1) * w / 3, y, w / 3, h) end
  elseif code == "de" then
    for i, c in ipairs({FLAG.black, FLAG.red, FLAG.gold}) do band(c, x, y + (i - 1) * h / 3, w, h / 3) end
  elseif code == "es" then
    band(FLAG.esred, x, y, w, h)
    band(FLAG.yellow, x, y + h / 4, w, h / 2)
  elseif code == "en" then
    band(FLAG.navy, x, y, w, h)
    diagonal(FLAG.white, x, y, w, h, 2)
    diagonal(FLAG.white, x, y, w, h, 2, true)
    diagonal(FLAG.red, x, y, w, h, 0.75)
    diagonal(FLAG.red, x, y, w, h, 0.75, true)
    local cx, cy = x + w / 2, y + h / 2
    band(FLAG.white, cx - 1.5, y, 3, h)
    band(FLAG.white, x, cy - 1.5, w, 3)
    band(FLAG.red, cx - 1, y, 2, h)
    band(FLAG.red, x, cy - 1, w, 2)
  end
  lg.setColor(1, 1, 1, 1)
end

-- y effettiva di un pulsante (si solleva al passaggio del mouse), per
-- disegnarci sopra la bandiera allineata.
function Language.buttonY(b)
  local hk = b.enabled ~= false and (b.hk or (b.hover and 1 or 0)) or 0
  return math.floor((b.y - hk * 1.5 + (b.press or 0) * 2) * 2 + 0.5) / 2
end

---------------------------------------------------------------- scena

function Language:enter(params)
  params = params or {}
  self.first = params.first or false
  self.t = 0
  if self.first and G.display then G.display.setTheme("title") end
  self.buttons = {}
  for i, code in ipairs(I18n.LANGS) do
    local current = not self.first and code == I18n.current
    local b = W.button{x = BTN_X, y = BTN_Y + (i - 1) * BTN_STEP, w = BTN_W, h = BTN_H, label = I18n.NAMES[code],
      style = current and "primary" or "secondary", onClick = function() self:choose(code) end}
    b.lang = code
    self.buttons[i] = b
  end
end

function Language:choose(code)
  I18n.set(code)
  if G.settings then G.settings.set("lang", code) end
  Sfx.play("coin")
  if self.first then Scenes.go("title") else Scenes.pop() end
end

function Language:update(dt)
  self.t = self.t + dt
end

function Language:draw()
  local F = G.fonts
  if not self.first then W.dim(0.55) end
  W.panel(PX, PY, PW, PH, "dark")
  -- al primo avvio l'invito scorre nelle cinque lingue
  local text, alpha
  if self.first then
    local period = 1.8
    local i = math.floor(self.t / period) % #I18n.LANGS + 1
    local ph = (self.t % period) / period
    text = I18n.strings(I18n.LANGS[i])["lang.choose"]
    alpha = math.min(1, ph * 6, (1 - ph) * 6)
  else
    text, alpha = I18n.t("lang.choose"), 1
  end
  W.text(text, 240, PY + 10, {font = F.small, color = P.gold, align = "center", alpha = alpha})
  love.graphics.setColor(P.ink[1], P.ink[2], P.ink[3], 0.6)
  love.graphics.rectangle("fill", PX + 12, PY + 26, PW - 24, 1)
  for _, b in ipairs(self.buttons) do
    W.drawButton(b)
    Language.drawFlag(b.lang, b.x + 7, Language.buttonY(b) + 4, 15, 10)
  end
end

function Language:pointer(x, y) W.updateButtons(self.buttons, x, y) end
function Language:press(x, y) W.pressButtons(self.buttons, x, y) end
function Language:key(k)
  if k == "escape" and not self.first then Scenes.pop() end
end

return Language

-- Avviso sopra il titolo: è uscita una versione nuova.
-- Aggiorna apre la pagina della release, Dopo lo richiede al prossimo avvio,
-- Salta non lo chiede più per questa versione (per la successiva sì).
local P = require("src.gfx.palette")
local W = require("src.ui.widgets")
local Scenes = require("src.ui.scenes")
local I18n = require("src.i18n")
local Settings = require("src.settings")
local Latest = require("src.net.latest")
local VERSION = require("src.version")

local UpdateUI = {}

local PX, PY, PW, PH = 120, 82, 240, 96

function UpdateUI:enter(params)
  self.version = params and params.version or "?"
  local y, w, gap = PY + PH - 26, 68, 6
  local x = 240 - (3 * w + 2 * gap) / 2
  local function add(i, tkey, style, fn)
    return W.button{x = x + (i - 1) * (w + gap), y = y, w = w, h = 16, tkey = tkey, style = style, onClick = fn}
  end
  self.buttons = {
    add(1, "update.update", "primary", function() love.system.openURL(Latest.URL); Scenes.pop() end),
    add(2, "update.later", "secondary", function() Scenes.pop() end),
    add(3, "update.skip", "secondary", function() Settings.set("skipVersion", self.version); Scenes.pop() end),
  }
  self.focus = 1
end

function UpdateUI:draw()
  local F = G.fonts
  W.dim(0.6)
  W.panel(PX, PY, PW, PH, "gold")
  W.text(I18n.t("update.title"), 240, PY + 12, {font = F.big, color = P.gold, align = "center"})
  W.text(I18n.t("update.versions", {new = self.version, mine = VERSION}), 240, PY + 36, {font = F.small, color = P.cream, align = "center"})
  for i, b in ipairs(self.buttons) do
    if self.keyboard then b.hk = (i == self.focus) and 1 or 0 end
  end
  W.drawButtons(self.buttons)
end

function UpdateUI:pointer(x, y)
  self.keyboard = false
  W.updateButtons(self.buttons, x, y)
end

function UpdateUI:press(x, y) W.pressButtons(self.buttons, x, y) end

function UpdateUI:key(k)
  if k == "escape" then
    Scenes.pop()
  elseif k == "left" or k == "right" then
    self.keyboard = true
    self.focus = (self.focus - 1 + (k == "left" and -1 or 1)) % #self.buttons + 1
  elseif k == "return" or k == "kpenter" then
    W.click(self.buttons[self.focus])
  end
end

return UpdateUI

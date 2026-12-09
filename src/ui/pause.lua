-- Menu di pausa (Esc sul tavolo).
local P = require("src.gfx.palette")
local W = require("src.ui.widgets")
local Scenes = require("src.ui.scenes")
local I18n = require("src.i18n")

local Pause = {}

function Pause:enter(params)
  params = params or {}
  self.onAbandon = params.onAbandon
  self.confirm = params.confirm or false
  local x, w, h = 190, 100, 16
  self.buttons = {
    W.button{x = x, y = 92, w = w, h = h, tkey = "pause.resume", style = "primary", onClick = function() Scenes.pop() end},
    W.button{x = x, y = 114, w = w, h = h, tkey = "common.options", style = "secondary", onClick = function() Scenes.push("options") end},
    W.button{x = x, y = 136, w = w, h = h, tkey = "common.rules", style = "secondary", onClick = function() Scenes.push("rules") end},
    W.button{x = x, y = 166, w = w, h = h, tkey = "pause.abandon", style = "danger", onClick = function() self.confirm = true end},
  }
  self.confirmButtons = {
    W.button{x = 160, y = 150, w = 76, h = 16, tkey = "pause.abandonYes", style = "danger", onClick = function()
      self.confirm = false
      Scenes.pop()
      if self.onAbandon then self.onAbandon() end
    end},
    W.button{x = 244, y = 150, w = 76, h = 16, tkey = "common.no", style = "secondary", onClick = function() self.confirm = false end},
  }
end

function Pause:draw()
  local F = G.fonts
  W.dim(0.6)
  W.panel(170, 56, 140, 140, "dark")
  W.text(I18n.t("pause.title"), 240, 64, {font = F.big, color = P.gold, align = "center"})
  W.drawButtons(self.buttons)
  if self.confirm then
    W.dim(0.5)
    W.panel(140, 100, 200, 76, "boss")
    W.text(I18n.t("pause.abandonQ"), 240, 110, {font = F.small, color = P.white, align = "center"})
    W.text(I18n.t("pause.abandonNote"), 240, 124, {font = F.small, color = P.textDim, align = "center"})
    W.drawButtons(self.confirmButtons)
  end
end

function Pause:pointer(x, y)
  W.updateButtons(self.confirm and self.confirmButtons or self.buttons, x, y)
end

function Pause:press(x, y)
  W.pressButtons(self.confirm and self.confirmButtons or self.buttons, x, y)
end

function Pause:key(k)
  if k ~= "escape" then return end
  if self.confirm then self.confirm = false else Scenes.pop() end
end

return Pause

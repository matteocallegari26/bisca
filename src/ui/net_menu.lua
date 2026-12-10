-- Menu del tavolo in rete (Esc). La partita sotto continua.
local P = require("src.gfx.palette")
local W = require("src.ui.widgets")
local Scenes = require("src.ui.scenes")
local I18n = require("src.i18n")

local NetMenu = {}

function NetMenu:enter(params)
  self.online = params.online or G.online
  self.confirm = params.confirm or false
  local x, w, h = 180, 120, 16
  self.buttons = {
    W.button{x = x, y = 92, w = w, h = h, tkey = "mp.goOn", style = "primary", onClick = function() Scenes.pop() end},
    W.button{x = x, y = 114, w = w, h = h, tkey = "common.options", style = "secondary", onClick = function() Scenes.push("options") end},
    W.button{x = x, y = 136, w = w, h = h, tkey = "common.rules", style = "secondary", onClick = function() Scenes.push("rules", {page = 5}) end},
    W.button{x = x, y = 166, w = w, h = h, tkey = "mp.leave", style = "danger", onClick = function() self.confirm = true end},
  }
  self.confirmButtons = {
    W.button{x = 160, y = 152, w = 76, h = 16, tkey = "mp.leaveYes", style = "danger", onClick = function()
      self.confirm = false
      Scenes.pop()
      self.online:leave()
    end},
    W.button{x = 244, y = 152, w = 76, h = 16, tkey = "common.no", style = "secondary", onClick = function() self.confirm = false end},
  }
end

-- Cosa succede a chi esce adesso.
function NetMenu:note()
  local o = self.online
  if o.mode == "lan" and o:isHost() then return I18n.t("mp.leaveHost") end
  local t = Scenes.registry.netTable
  if t and t.flow and not t.flow.watching and o.room and o.room.state == "game" then return I18n.t("mp.leaveNote") end
end

function NetMenu:draw()
  local F = G.fonts
  W.dim(0.6)
  W.panel(160, 56, 160, 140, "dark")
  W.text(I18n.t("mp.menuTitle"), 240, 64, {font = F.big, color = P.gold, align = "center"})
  W.drawButtons(self.buttons)
  if self.confirm then
    W.dim(0.5)
    W.panel(130, 92, 220, 86, "boss")
    W.text(I18n.t("mp.leaveQ"), 240, 103, {font = F.small, color = P.white, align = "center"})
    local note = self:note()
    if note then W.text(note, 142, 118, {font = F.small, color = P.creamDark, width = 196, align = "center"}) end
    W.drawButtons(self.confirmButtons)
  end
end

local function active(self) return self.confirm and self.confirmButtons or self.buttons end
function NetMenu:pointer(x, y) W.updateButtons(active(self), x, y) end
function NetMenu:press(x, y) W.pressButtons(active(self), x, y) end
function NetMenu:key(k)
  if k ~= "escape" then return end
  if self.confirm then self.confirm = false else Scenes.pop() end
end

return NetMenu

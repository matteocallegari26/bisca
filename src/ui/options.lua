-- Finestra delle opzioni (si apre sopra il titolo o sopra la pausa).
local P = require("src.gfx.palette")
local W = require("src.ui.widgets")
local Scenes = require("src.ui.scenes")
local Sfx = require("src.audio.sfx")
local I18n = require("src.i18n")
local Language = require("src.ui.language")
local Platform = require("src.platform")

local Options = {}

local PX, PY, PW, PH = 80, 30, 320, 210
local ROW_Y = {64, 90, 116, 142, 168}
-- su telefono non c'è la riga Schermo (Finestra / Schermo intero): il gioco è sempre a tutto schermo
local function rows()
  local keys = {"options.speed", "options.volume", "options.crt", "options.screen", "options.language"}
  if Platform.mobile() then table.remove(keys, 4) end
  return keys
end
local CX = 190

local function settings() return G.settings end

function Options:enter(params)
  local S = settings()
  self.rows, self.rowY = rows(), ROW_Y
  self.buttons = {}
  self.groups = {}
  local function group(key, y, values, labels, widths, apply)
    local list = {}
    local x = CX
    for i, v in ipairs(values) do
      local o = {x = x, y = y, w = widths[i], h = 14, style = "secondary",
        onClick = function() apply(v); self:refresh() end}
      if labels[i]:find("%.") then o.tkey = labels[i] else o.label = labels[i] end
      local b = W.button(o)
      b.value = v
      list[#list + 1] = b
      self.buttons[#self.buttons + 1] = b
      x = x + widths[i] + 4
    end
    self.groups[key] = list
  end
  group("speed", ROW_Y[1], {1, 2, 4}, {"1×", "2×", "4×"}, {34, 34, 34},
    function(v) S.set("speed", v) end)
  group("crt", ROW_Y[3], {"spento", "leggero", "pieno"}, {"options.crtOff", "options.crtLight", "options.crtFull"},
    {56, 56, 56}, function(v) S.set("crt", v) end)
  if not Platform.mobile() then group("fullscreen", ROW_Y[4], {false, true}, {"options.window", "options.fullscreen"}, {70, 92},
    function(v)
      if love.window and love.window.getFullscreen() ~= v and G.toggleFullscreen then G.toggleFullscreen() end
      S.set("fullscreen", v)
    end)
  end
  local function vol(delta)
    local v = math.floor(S.get("volume") * 10 + 0.5) + delta
    S.set("volume", math.max(0, math.min(10, v)) / 10)
    Sfx.play("coin")
  end
  self.volMinus = W.button{x = CX, y = ROW_Y[2], w = 16, h = 14, label = "-", style = "secondary", onClick = function() vol(-1) end}
  self.volPlus = W.button{x = CX + 104, y = ROW_Y[2], w = 16, h = 14, label = "+", style = "secondary", onClick = function() vol(1) end}
  self.buttons[#self.buttons + 1] = self.volMinus
  self.buttons[#self.buttons + 1] = self.volPlus
  -- lingua: nome nella propria lingua, con la bandiera; apre la scelta
  self.langButton = W.button{x = CX, y = ROW_Y[#self.rows], w = 92, h = 14, style = "secondary",
    labelFn = function() return I18n.NAMES[I18n.current] end,
    onClick = function() Scenes.push("language") end}
  self.buttons[#self.buttons + 1] = self.langButton
  self.back = W.button{x = 200, y = 206, w = 80, h = 16, tkey = "common.back", style = "primary", onClick = function() Scenes.pop() end}
  -- Trasferisci dati: solo dal titolo (con una partita aperta i salvataggi
  -- verrebbero riscritti subito dopo). Accanto a Indietro, centrati insieme.
  if params and params.fromTitle then
    self.transferButton = W.button{x = 138, y = 206, w = 120, h = 16, tkey = "transfer.button", style = "secondary",
      onClick = function() Scenes.push("transfer") end}
    self.back.x = 266
    self.buttons[#self.buttons + 1] = self.transferButton
  end
  self.buttons[#self.buttons + 1] = self.back
  self:refresh()
end

function Options:refresh()
  local S = settings()
  for key, list in pairs(self.groups) do
    local cur = S.get(key)
    for _, b in ipairs(list) do b.style = (b.value == cur) and "primary" or "secondary" end
  end
end

function Options:draw()
  local F = G.fonts
  W.dim(0.55)
  W.panel(PX, PY, PW, PH, "dark")
  W.text(I18n.t("options.title"), 240, PY + 8, {font = F.big, color = P.gold, align = "center"})
  for i, key in ipairs(self.rows) do
    W.text(I18n.t(key), PX + 20, W.textY(F.small, ROW_Y[i], 14), {font = F.small, color = P.text})
  end
  -- barra del volume
  local v = math.floor(settings().get("volume") * 10 + 0.5)
  for i = 1, 10 do
    local x = CX + 20 + (i - 1) * 8
    love.graphics.setColor(P.ink)
    love.graphics.rectangle("fill", x, ROW_Y[2] + 2, 7, 10)
    love.graphics.setColor(i <= v and P.gold or P.panelLight)
    love.graphics.rectangle("fill", x + 1, ROW_Y[2] + 3, 5, 8)
  end
  love.graphics.setColor(1, 1, 1, 1)
  W.text(tostring(v * 10) .. "%", CX + 126, W.textY(F.small, ROW_Y[2], 14), {font = F.small, color = P.text})
  W.text(I18n.t("options.saved"), 240, 190, {font = F.small, color = P.textDim, align = "center"})
  W.drawButtons(self.buttons)
  local lb = self.langButton
  Language.flagOn(lb, I18n.current, 6, 12, 8)
end

function Options:pointer(x, y) W.updateButtons(self.buttons, x, y) end
function Options:press(x, y) W.pressButtons(self.buttons, x, y) end
function Options:key(k) if k == "escape" then Scenes.pop() end end

return Options

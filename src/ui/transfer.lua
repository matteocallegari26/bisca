-- Finestra "Trasferisci dati" (dalle Opzioni aperte dal titolo).
-- Viste: "choose" (Invia da qui / Ricevi qui), "send" (il codice e il tempo
-- che resta), "receive" (si scrive il codice), "confirm" (la partita di qui
-- verrà sostituita), "done", "error" (Esci / Riprova). Annullare o chiudere
-- non cancella mai niente.
local P = require("src.gfx.palette")
local W = require("src.ui.widgets")
local Scenes = require("src.ui.scenes")
local I18n = require("src.i18n")
local Transfer = require("src.net.transfer")
local Code = require("src.net.transfer_code")
local LocalIP = require("src.net.localip")

local UI = {}

local PX, PY, PW, PH = 80, 30, 320, 210   -- come le Opzioni: le copre del tutto
local TW = 280                       -- larghezza dei testi a capo
local BOTTOM = 206                   -- riga dei tasti in basso

local function button(x, y, w, tkey, style, fn)
  return W.button{x = x, y = y, w = w, h = 16, tkey = tkey, style = style, onClick = fn}
end

-- due tasti affiancati e centrati
local function pair(y, w, a, b)
  local x = 240 - w - 4
  return {button(x, y, w, a[1], a[2], a[3]), button(240 + 4, y, w, b[1], b[2], b[3])}
end

function UI:enter()
  self.view = "choose"
  self.chooseButtons = pair(136, 118,
    {"transfer.send", "primary", function() self:startSend() end},
    {"transfer.receive", "secondary", function() self:showReceive() end})
  self.chooseButtons[3] = button(200, BOTTOM, 80, "common.back", "secondary", function() Scenes.pop() end)
  self.sendButtons = {button(200, BOTTOM, 80, "transfer.cancel", "secondary", function() self:stop(); self.view = "choose" end)}
  self.field = W.field{x = 176, y = 106, w = 128, h = 20, max = 8, font = G.fonts and G.fonts.big, clean = Code.clean,
    onChange = function() self:refresh() end, onSubmit = function() self:startReceive() end}
  self.goButton = button(200, 140, 80, "transfer.go", "primary", function() self:startReceive() end)
  self.receiveButtons = {self.goButton, button(200, BOTTOM, 80, "common.back", "secondary", function() self:stop(); self.view = "choose" end)}
  self.confirmButtons = pair(BOTTOM, 110,
    {"transfer.replace", "danger", function() if self.receiver then self.receiver:accept() end end},
    {"common.no", "secondary", function() self:stop(); self.view = "choose" end})
  self.doneButtons = {button(200, BOTTOM, 80, "transfer.ok", "primary", function() Scenes.pop() end)}
  self.errorButtons = pair(BOTTOM, 90,
    {"transfer.exit", "secondary", function() Scenes.pop() end},
    {"transfer.retry", "primary", function() self:retry() end})
  self:refresh()
end

function UI:refresh()
  self.goButton.enabled = #self.field.value == 8 and not self.receiver
end

function UI:stop()
  if self.sender then self.sender:cancel() end
  if self.receiver then self.receiver:cancel() end
  self.sender, self.receiver = nil, nil
  self:refresh()
end

function UI:fail(key)
  self:stop()
  self.field:setFocus(false)          -- sul telefono si chiude la tastiera
  self.view, self.errKey = "error", key
end

function UI:startSend()
  self:stop()
  self.mode = "send"
  local ip = LocalIP.get()
  if not ip then return self:fail("transfer.noNet") end
  local s = Transfer.sender{ip = ip}
  if s.state == "error" then return self:fail(s.errKey) end
  self.sender, self.view = s, "send"
end

function UI:showReceive()
  self:stop()
  self.mode, self.view = "receive", "receive"
  self.field:set("")
  self.field:setFocus(true)
  self:refresh()
end

function UI:startReceive()
  if #self.field.value ~= 8 or self.receiver then return end
  local ip = LocalIP.get()
  if not ip then return self:fail("transfer.noNet") end
  local r, err = Transfer.receiver(self.field.value, {ip = ip})
  if not r then return self:fail(err) end
  self.receiver = r
  self.field:setFocus(false)
  self:refresh()
end

function UI:retry()
  if self.mode == "send" then self:startSend() else self:showReceive() end
end

function UI:update(dt)
  local s, r = self.sender, self.receiver
  if s then
    s:update()
    if s.state == "done" then
      self.sender, self.view, self.doneKey = nil, "done", "transfer.sent"
    elseif s.state == "expired" or s.state == "error" then
      self:fail(s.errKey or "transfer.expired")
    end
  end
  if r then
    r:update()
    if r.state == "confirm" then
      self.view = "confirm"
    elseif r.state == "done" and self.view ~= "done" then
      self.view, self.doneKey = "done", "transfer.received"
    elseif r.state == "error" then
      self:fail(r.errKey)
    end
  end
end

function UI:leave() self:stop(); self.field:setFocus(false) end

function UI:buttons()
  return self[self.view .. "Buttons"] or {}
end

local function wrap(text, y, color)
  W.text(text, 240 - TW / 2, y, {font = G.fonts.small, color = color or P.text, width = TW, align = "center"})
end

function UI:draw()
  local F, lg = G.fonts, love.graphics
  W.dim(0.55)
  W.panel(PX, PY, PW, PH, "dark")
  W.text(I18n.t("transfer.title"), 240, PY + 8, {font = F.big, color = P.gold, align = "center"})
  local v = self.view
  if v == "choose" then
    wrap(I18n.t("transfer.note"), 84)
  elseif v == "send" and self.sender then
    -- il codice, grande
    local code = Code.format(self.sender.code)
    local w = F.big:getWidth(code) * 2
    lg.push(); lg.translate(240 - w / 2, 72); lg.scale(2, 2)
    W.text(code, 0, 0, {font = F.big, color = P.white})
    lg.pop()
    wrap(I18n.t("transfer.sendHint"), 118)
    if self.sender.state == "sending" then
      W.text(I18n.t("transfer.sending"), 240, 164, {font = F.small, color = P.gold, align = "center"})
    else
      local left = math.ceil(self.sender:left())
      local t = ("%d:%02d"):format(math.floor(left / 60), left % 60)
      W.text(I18n.t("transfer.valid", {t = t}), 240, 164, {font = F.small, color = P.textDim, align = "center"})
    end
  elseif v == "receive" then
    wrap(I18n.t("transfer.codeHint"), 82)
    self.field:draw()
    if self.receiver then
      W.text(I18n.t("transfer.connecting"), 240, 164, {font = F.small, color = P.gold, align = "center"})
    end
  elseif v == "confirm" then
    wrap(I18n.t("transfer.replaceQ"), 118, P.cream)
  elseif v == "done" then
    wrap(I18n.t(self.doneKey or "transfer.received"), 118, P.cream)
  elseif v == "error" then
    wrap(I18n.t(self.errKey or "transfer.bad"), 114, P.cream)
  end
  W.drawButtons(self:buttons())
end

function UI:pointer(x, y) W.updateButtons(self:buttons(), x, y) end

function UI:press(x, y)
  if self.view == "receive" and not self.receiver then self.field:press(x, y) end
  W.pressButtons(self:buttons(), x, y)
end

function UI:text(t)
  if self.view == "receive" and not self.receiver then self.field:text(t) end
end

function UI:key(k, ctrl)
  if self.view == "receive" and not self.receiver and k ~= "escape" and self.field:key(k, ctrl) then return end
  if k ~= "escape" then return end
  -- Esc: indietro; annullare non cancella niente
  if self.view == "choose" or self.view == "done" or self.view == "error" then
    Scenes.pop()
  else
    self:stop()
    self.view = "choose"
  end
end

return UI

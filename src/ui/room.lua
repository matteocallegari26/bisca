-- Stanza d'attesa: codice, pubblica o privata, gli otto posti, inizio.
local P = require("src.gfx.palette")
local W = require("src.ui.widgets")
local I18n = require("src.i18n")
local Scenes = require("src.ui.scenes")

local Room = {}

local X0, WID = 36, 408
local CW, CH, GAP = 99, 57, 4
local GRID_Y = 96

function Room:enter(params)
  if G.display then G.display.setTheme("title") end
  self.online = params and params.online or G.online
  self.t, self.copied = 0, 0
  self.mouse = {x = -100, y = -100}
  local o = self.online
  self.copyButton = W.button{x = X0 + 128, y = 49, w = 62, h = 18, style = "secondary",
    labelFn = function() return I18n.t(self.copied > 0 and "room.copied" or "room.copy") end,
    onClick = function()
      if love.system and o.room then love.system.setClipboardText(o.room.code) end
      self.copied = 1.6
    end}
  local function vis(x, v, key)
    return W.button{x = x, y = 41, w = 88, h = 16, tkey = key, onClick = function() o:setPublic(v) end}
  end
  self.visButtons = {[true] = vis(X0 + 212, true, "mp.public"), [false] = vis(X0 + 304, false, "mp.private")}
  self.leaveButton = W.button{x = X0, y = 238, w = 84, h = 18, tkey = "room.leave", style = "danger", onClick = function() self:askLeave() end}
  self.startButton = W.button{x = X0 + WID - 110, y = 236, w = 110, h = 22, tkey = "room.start", style = "primary",
    font = G.fonts and G.fonts.big, onClick = function() o:start() end}
  self.kickButtons = {}
  for i = 1, 8 do
    local x, y = self:cell(i)
    self.kickButtons[i] = W.button{x = x + CW - 16, y = y + 4, w = 12, h = 12, label = "✗", style = "danger", visible = false,
      onClick = function() local m = o.room and o.room.members[i]; if m then o:kick(m.id) end end}
  end
  self.confirm = false
  self.confirmButtons = {
    W.button{x = 160, y = 152, w = 76, h = 16, tkey = "mp.leaveYes", style = "danger", onClick = function() self.confirm = false; o:leave() end},
    W.button{x = 244, y = 152, w = 76, h = 16, tkey = "common.no", style = "secondary", onClick = function() self.confirm = false end},
  }
end

function Room:cell(i)
  return X0 + ((i - 1) % 4) * (CW + GAP), GRID_Y + math.floor((i - 1) / 4) * (CH + GAP)
end

-- Chi ospita in rete locale chiude la stanza a tutti: se c'è gente, si chiede.
function Room:askLeave()
  local o = self.online
  if o.mode == "lan" and o:isHost() and #o.room.members > 1 then self.confirm = true else o:leave() end
end

function Room:activeButtons()
  if self.confirm then return self.confirmButtons end
  local l = {self.copyButton, self.leaveButton, self.startButton, self.visButtons[true], self.visButtons[false]}
  for _, b in ipairs(self.kickButtons) do l[#l + 1] = b end
  return l
end

function Room:update(dt)
  self.t = self.t + dt
  self.copied = math.max(0, self.copied - dt)
  local o = self.online
  local r = o.room
  if not r then
    if not Scenes.going then Scenes.go("online") end
    return
  end
  if r.state == "game" then
    if not Scenes.going then Scenes.go("netTable") end
    return
  end
  local host = o:isHost()
  for v, b in pairs(self.visButtons) do
    b.visible = host
    b.style = v == r.public and "primary" or "ghost"
  end
  self.startButton.visible = host
  self.startButton.enabled = #r.members >= 2
  for i, b in ipairs(self.kickButtons) do
    local m = r.members[i]
    b.visible = host and m ~= nil and m.id ~= o.me
  end
  W.updateButtons(self:activeButtons(), self.mouse.x, self.mouse.y)
end

-- Coroncina di chi ospita.
local function crown(x, y)
  local lg = love.graphics
  local function shape(c, g)
    lg.setColor(c)
    lg.polygon("fill", x - 6 - g, y - 3 - g, x - 3, y + 0.5 - g, x - 3, y + 4 + g, x - 5 - g, y + 4 + g)
    lg.polygon("fill", x + 6 + g, y - 3 - g, x + 3, y + 0.5 - g, x + 3, y + 4 + g, x + 5 + g, y + 4 + g)
    lg.polygon("fill", x - 3.5, y + 4 + g, x, y - 5 - g * 1.5, x + 3.5, y + 4 + g)
  end
  shape(P.ink, 1); shape(P.gold, 0)
  lg.setColor(P.red); lg.circle("fill", x, y + 1.5, 1)
  lg.setColor(1, 1, 1, 1)
end

function Room:draw()
  local lg, F, o = love.graphics, G.fonts, self.online
  local r = o.room or self.last
  if not r then return end
  self.last = r
  W.sign(I18n.t("mp.room"), 240, 15)
  W.panel(X0, 30, WID, 60, "dark")
  W.text(I18n.t("room.code"), X0 + 14, 38, {font = F.small, color = P.textDim})
  lg.push(); lg.translate(X0 + 14, 48); lg.scale(2, 2)
  W.text(r.code, 0, 0, {font = F.big, color = P.gold})
  lg.pop()
  W.drawButton(self.copyButton)
  local host = o:isHost()
  if host then
    W.drawButtons({self.visButtons[true], self.visButtons[false]})
  else
    W.text(I18n.t(r.public and "mp.public" or "mp.private"), X0 + 302, 42, {font = F.big, color = P.white, align = "center"})
  end
  W.text(I18n.t(r.public and "room.hintPublic" or "room.hintPrivate"), X0 + 206, 62, {font = F.small, color = P.textDim, width = 192, align = "center"})

  for i = 1, r.max do
    local x, y = self:cell(i)
    local m = r.members[i]
    if m then
      local me = m.id == o.me
      W.panel(x, y, CW, CH, me and "gold" or "dark")
      W.portrait(G.sprites.bot[m.avatar], x + CW / 2, y + 22 + math.sin(self.t * 2 + i) * 0.5)
      W.text(me and m.name .. " (" .. I18n.t("room.you") .. ")" or m.name, x + CW / 2, y + CH - 15, {font = F.small, color = me and P.gold or P.white, align = "center"})
      if m.id == r.host then crown(x + 14, y + 12) end
      W.drawButton(self.kickButtons[i])
    else
      W.slot(x, y, CW, CH)
      W.text(I18n.t("room.free"), x + CW / 2, y + CH / 2 - 5, {font = F.small, color = P.textDim, align = "center", alpha = 0.7})
    end
  end

  W.drawButtons({self.leaveButton, self.startButton})
  local msg, col
  if o.error then msg, col = I18n.t(o.error), P.red
  elseif #r.members < 2 then msg, col = I18n.t("net.needTwo"), P.cream
  elseif not host then
    local hm = o:member(r.host)
    msg, col = I18n.t("room.wait", {name = hm and hm.name or "?"}), P.cream
  end
  if msg then
    W.text(msg, host and X0 + 190 or X0 + 250, 242, {font = F.small, color = col, align = "center", alpha = 0.75 + 0.25 * math.sin(self.t * 3)})
  end
  if self.confirm then
    W.dim(0.5)
    W.panel(130, 92, 220, 86, "boss")
    W.text(I18n.t("mp.leaveQ"), 240, 103, {font = F.small, color = P.white, align = "center"})
    W.text(I18n.t("mp.leaveHost"), 142, 118, {font = F.small, color = P.creamDark, width = 196, align = "center"})
    W.drawButtons(self.confirmButtons)
  end
end

function Room:pointer(x, y) self.mouse.x, self.mouse.y = x, y end
function Room:press(x, y) W.pressButtons(self:activeButtons(), x, y) end
function Room:key(k)
  if k == "escape" then
    if self.confirm then self.confirm = false else self:askLeave() end
  elseif k == "return" and not self.confirm and self.startButton.visible and self.startButton.enabled then
    W.click(self.startButton)
  end
end

return Room

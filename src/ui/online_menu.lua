-- Ingresso del multigiocatore: nome, rete locale o internet, nuova stanza
-- (pubblica o privata), codice, elenco delle stanze pubbliche.
local P = require("src.gfx.palette")
local W = require("src.ui.widgets")
local I18n = require("src.i18n")
local Scenes = require("src.ui.scenes")
local Online = require("src.net.online")
local Ports = require("src.net.ports")
local Rooms = require("src.net.rooms")
local Latest = require("src.net.latest")
local VERSION = require("src.version")

local Menu = {}

local LX, LW, RX, RW, PY, PH = 12, 192, 212, 256, 30, 208
local IX, IW = LX + 12, LW - 24
local ROWS, ROW_H, LIST_Y = 7, 22, PY + 27

local function setting(k) return G.settings and G.settings.get(k) end
local function save(k, v) if G.settings then G.settings.set(k, v) end end

-- Nome da usare: quello scritto, o uno di riserva nella lingua del gioco.
local function nameOrDefault(s)
  local n = Rooms.cleanName(s)
  return n ~= "" and n or Rooms.cleanName(I18n.t("mp.defaultName"))
end

function Menu:enter(params)
  if G.display then G.display.setTheme("title") end
  self.t, self.page = 0, 1
  self.mouse = {x = -100, y = -100}
  if self.public == nil then self.public = true end
  local server = setting("server")
  if not server or server == "" then server = Ports.server end
  if params and params.online then G.online = params.online end
  if not G.online then
    G.online = Online.new{name = nameOrDefault(setting("name")), mode = setting("netMode") or "lan", server = server}
    self:open(G.online.mode)
  end
  self.online = G.online

  self.nameField = W.field{x = IX, y = PY + 20, w = IW, h = 16, text = setting("name") or "", max = Rooms.NAME_MAX,
    hint = I18n.t("mp.defaultName"), clean = function(s) return Rooms.cleanName(s, true) end,
    onChange = function(v) save("name", v); self.online.name = nameOrDefault(v) end}
  self.serverField = W.field{x = IX, y = PY + 74, w = IW, h = 16, text = server, max = 60, hint = I18n.t("mp.serverHint"),
    clean = function(s) return (s:gsub("[^%w%.%-:]", "")) end,
    onChange = function(v) save("server", v); self.serverDirty = true end,
    onSubmit = function() self:applyServer() end}
  self.codeField = W.field{x = IX, y = 0, w = 84, h = 18, max = 5, font = G.fonts and G.fonts.big,
    clean = function(s) return (s:upper():gsub("[^A-Z]", "")) end, onSubmit = function() self:joinCode() end}
  self.fields = {self.nameField, self.serverField, self.codeField}

  local half = IW / 2 - 2
  local function mode(x, m, key)
    return W.button{x = x, y = PY + 54, w = half, h = 15, tkey = key, onClick = function() self:setMode(m) end}
  end
  local function vis(x, v, key)
    return W.button{x = x, y = 0, w = half, h = 15, tkey = key, onClick = function() self.public = v end}
  end
  self.modeButtons = {lan = mode(IX, "lan", "mp.lan"), net = mode(IX + half + 4, "net", "mp.net")}
  self.visButtons = {[true] = vis(IX, true, "mp.public"), [false] = vis(IX + half + 4, false, "mp.private")}
  self.createButton = W.button{x = IX, y = 0, w = IW, h = 18, tkey = "mp.create", style = "primary",
    onClick = function() self:blur(); self.online:create(self.public) end}
  self.joinButton = W.button{x = IX + 88, y = 0, w = IW - 88, h = 18, tkey = "mp.join", style = "primary", onClick = function() self:joinCode() end}
  self.backButton = W.button{x = LX, y = 246, w = 76, h = 16, tkey = "common.back", style = "secondary", onClick = function() self:back() end}
  self.prev = W.button{x = RX + RW - 78, y = PY + PH - 21, w = 18, h = 13, label = "<", style = "secondary", onClick = function() self.page = self.page - 1 end}
  self.next = W.button{x = RX + RW - 30, y = PY + PH - 21, w = 18, h = 13, label = ">", style = "secondary", onClick = function() self.page = self.page + 1 end}
  self.retry = W.button{x = RX + RW / 2 - 45, y = PY + 108, w = 90, h = 16, tkey = "mp.retry", style = "primary", onClick = function() self:open("net") end}
  self.rowButtons = {}
  for i = 1, ROWS do
    self.rowButtons[i] = W.button{x = RX + RW - 72, y = LIST_Y + (i - 1) * ROW_H + 3, w = 58, h = 14, style = "primary",
      labelFn = function() local r = self:row(i); return I18n.t(r and r.state == "game" and "mp.watch" or "mp.join") end,
      onClick = function() local r = self:row(i); if r then self:blur(); self.online:join(r) end end}
  end
  -- versione vecchia: si può solo scaricare quella nuova o tornare indietro
  self.downloadButton = W.button{x = 126, y = 168, w = 110, h = 18, tkey = "update.download", style = "primary", onClick = function() self:download() end}
  self.oldBackButton = W.button{x = 244, y = 168, w = 110, h = 18, tkey = "common.back", style = "secondary", onClick = function() self:back() end}
  self.oldButtons = {self.downloadButton, self.oldBackButton}
  if G.mode == "game" then Latest.check() end
  self:layout()
  if love.keyboard then love.keyboard.setKeyRepeat(true) end
end

function Menu:leave()
  for _, f in ipairs(self.fields or {}) do f:setFocus(false) end
  if love.keyboard then love.keyboard.setKeyRepeat(false) end
end

-- Apre (o riapre) la ricerca delle stanze nel modo scelto.
function Menu:open(mode)
  local o = G.online
  o:setMode(mode)
  self.serverDirty = false
  -- indirizzo non ancora scritto: non è un errore, lo dice l'elenco
  if mode == "net" and o.server == "" then o.error = nil end
end

function Menu:setMode(mode)
  save("netMode", mode)
  self.page = 1
  self:open(mode)
  self:layout()
end

function Menu:applyServer()
  if not self.serverDirty then return end
  self.online.server = self.serverField.value
  self:open("net")
end

-- Righe del riquadro a sinistra. Sotto la scelta della rete c'è l'indirizzo
-- del server (internet) o una riga d'aiuto (rete locale).
function Menu:layout()
  local net = self.online.mode == "net"
  self.serverField.visible = net
  local y = PY + 98
  self.hostY = y
  for _, b in pairs(self.visButtons) do b.y = y + 10 end
  self.createButton.y = y + 29
  self.codeY = y + 56
  self.codeField.y, self.joinButton.y = self.codeY + 10, self.codeY + 10
end

function Menu:blur()
  for _, f in ipairs(self.fields) do f:setFocus(false) end
  self:applyServer()
end

function Menu:joinCode()
  if self:checking() then return end      -- anche con Invio, non solo con il pulsante
  self:blur()
  self.online:join(self.codeField.value)
end

function Menu:back()
  self:blur()
  G.online:close()
  G.online = nil
  Scenes.go("title")
end

function Menu:download() love.system.openURL(Latest.URL) end

-- Finché non si sa se la versione va bene non si apre e non si entra.
function Menu:old() return Latest.state == "old" end
function Menu:checking() return Latest.state == "checking" end

function Menu:pages() return math.max(1, math.ceil(#self.online.rooms / ROWS)) end
function Menu:row(i) return self.online.rooms[(self.page - 1) * ROWS + i] end

function Menu:activeButtons()
  local l = {self.modeButtons.lan, self.modeButtons.net, self.visButtons[true], self.visButtons[false], self.createButton,
    self.joinButton, self.backButton, self.prev, self.next, self.retry}
  for _, b in ipairs(self.rowButtons) do l[#l + 1] = b end
  return l
end

function Menu:update(dt)
  self.t = self.t + dt
  Latest.update()
  if self:old() then return W.updateButtons(self.oldButtons, self.mouse.x, self.mouse.y) end
  local o = self.online
  if o.room then
    if not Scenes.going then Scenes.go("room") end
    return
  end
  self.page = math.max(1, math.min(self.page, self:pages()))
  local free = not o.busy
  for m, b in pairs(self.modeButtons) do b.style = m == o.mode and "primary" or "ghost"; b.enabled = free end
  for v, b in pairs(self.visButtons) do b.style = v == self.public and "primary" or "ghost"; b.enabled = free end
  local go = free and not self:checking()
  self.createButton.enabled = go
  self.joinButton.enabled = go and #self.codeField.value == 5
  self.prev.visible, self.next.visible = self:pages() > 1, self:pages() > 1
  self.prev.enabled, self.next.enabled = self.page > 1, self.page < self:pages()
  self.retry.visible = o.mode == "net" and not o.client and o.server ~= ""
  for i, b in ipairs(self.rowButtons) do
    local r = self:row(i)
    b.visible = r ~= nil
    b.enabled = go and r ~= nil and r.n < r.max
  end
  W.updateButtons(self:activeButtons(), self.mouse.x, self.mouse.y)
end

-- Cosa dire quando l'elenco è vuoto.
function Menu:emptyText()
  local o = self.online
  if o.mode == "lan" then return "mp.searching" end
  if o.server == "" then return "mp.noServerYet" end
  if not o.client then return o.error or "net.noServer" end
  return o.client.state == "ready" and "mp.noneNet" or "mp.connecting"
end

function Menu:draw()
  local lg, F, o = love.graphics, G.fonts, self.online
  W.sign(I18n.t("mp.title"), 240, 15)
  local function label(key, y) W.text(I18n.t(key), IX, y, {font = F.small, color = P.textDim}) end
  W.panel(LX, PY, LW, PH, "dark")
  label("mp.name", PY + 10)
  label("mp.where", PY + 43)
  label("mp.host", self.hostY)
  label("mp.haveCode", self.codeY)
  for _, f in ipairs(self.fields) do f:draw() end
  if o.mode == "lan" then W.text(I18n.t("mp.lanHint"), IX, PY + 73, {font = F.small, color = P.textDim, width = IW}) end
  W.drawButtons({self.modeButtons.lan, self.modeButtons.net, self.visButtons[true], self.visButtons[false], self.createButton, self.joinButton})

  W.panel(RX, PY, RW, PH, "dark")
  W.text(I18n.t("mp.list"), RX + RW / 2, PY + 11, {font = F.small, color = P.gold, align = "center"})
  if #o.rooms == 0 then
    W.text(I18n.t(self:emptyText()), RX + 20, PY + 84, {font = F.small, color = P.textDim, width = RW - 40, align = "center",
      alpha = o.mode == "lan" and 0.7 + 0.3 * math.sin(self.t * 3) or 1})
    W.drawButton(self.retry)
  end
  for i = 1, ROWS do
    local r = self:row(i)
    if r then
      local y = LIST_Y + (i - 1) * ROW_H
      W.well(RX + 10, y, RW - 20, ROW_H - 2)
      local ty = W.textY(F.small, y, ROW_H - 2)
      W.text(r.name, RX + 17, ty, {font = F.small, color = P.white})
      W.text(r.code, RX + 94, ty, {font = F.small, color = P.gold})
      -- un pallino per posto: pieni quelli occupati
      for k = 1, r.max do
        lg.setColor(k <= r.n and (r.state == "game" and P.orange or P.green) or P.panelEdge)
        lg.circle("fill", RX + 130 + ((k - 1) % 4) * 6, y + 6.5 + math.floor((k - 1) / 4) * 6.5, 2)
      end
      lg.setColor(1, 1, 1, 1)
      W.text(r.n .. "/" .. r.max, RX + 156, ty, {font = F.small, color = P.textDim})
      W.drawButton(self.rowButtons[i])
    end
  end
  if self.prev.visible then
    W.drawButtons({self.prev, self.next})
    W.text(self.page .. "/" .. self:pages(), RX + RW - 45, W.textY(F.small, PY + PH - 21, 13), {font = F.small, color = P.textDim, align = "center"})
  end

  W.drawButton(self.backButton)
  local msg, col
  if o.busy then msg, col = o.busy == "create" and "mp.creating" or "mp.joining", P.gold
  elseif o.error and not self.retry.visible then msg, col = o.error, P.red
  elseif o.left then msg, col = o.left, P.red
  elseif self:checking() then msg, col = "update.checking", P.gold
  elseif Latest.state == "unknown" then msg, col = "update.unknown", P.textDim end
  if msg then W.text(I18n.t(msg), 280, 250, {font = F.small, color = col, align = "center"}) end
  if self:old() then self:drawOld() end
end

function Menu:drawOld()
  local F = G.fonts
  W.dim(0.7)
  W.panel(112, 70, 256, 130, "boss")
  W.text(I18n.t("update.title"), 240, 82, {font = F.big, color = P.gold, align = "center"})
  W.text(I18n.t("update.body", {new = Latest.version or "?", mine = VERSION}), 126, 106, {font = F.small, color = P.cream, width = 228, align = "center"})
  W.drawButtons(self.oldButtons)
end

function Menu:pointer(x, y) self.mouse.x, self.mouse.y = x, y end

function Menu:press(x, y)
  if self:old() then return W.pressButtons(self.oldButtons, x, y) end
  local onField = false
  if not self.online.busy then
    for _, f in ipairs(self.fields) do if f:press(x, y) then onField = true end end
  end
  if onField then return end
  self:applyServer()
  W.pressButtons(self:activeButtons(), x, y)
end

function Menu:text(t)
  if self:old() then return end
  for _, f in ipairs(self.fields) do f:text(t) end
end

function Menu:key(k, ctrl)
  if self:old() then
    if k == "escape" then self:back() elseif k == "return" or k == "kpenter" then self:download() end
    return
  end
  if k == "tab" then
    local at = 0
    for i, f in ipairs(self.fields) do if f.focus then at = i end end
    repeat at = at % #self.fields + 1 until self.fields[at].visible
    for i, f in ipairs(self.fields) do if i ~= at then f:setFocus(false) end end
    self.fields[at]:setFocus(true)
    return
  end
  for _, f in ipairs(self.fields) do
    if f.focus then
      f:key(k, ctrl)
      if k == "return" or k == "kpenter" then f:setFocus(false) end
      return
    end
  end
  if k == "escape" then self:back() end
end

return Menu

-- Widget in pixel art: pulsanti, pannelli, testo con ombra, tooltip.
local P = require("src.gfx.palette")
local Font = require("src.gfx.font")
local Platform = require("src.platform")
local Sfx = require("src.audio.sfx")
local I18n = require("src.i18n")
local Frames = require("src.gfx.frames")

local Widgets = {}

local SCREEN_W, SCREEN_H = 480, 270
local WELL = P.hex("1f1b2a")
local BRASS = P.hex("b9822f")
local WOOD = P.hex("7a4a2a")

local STYLES = {
  primary   = {fill = P.gold, text = P.ink},
  secondary = {fill = P.blue, text = P.white},
  danger    = {fill = P.red, text = P.white},
  ghost     = {fill = P.panelLight, text = P.white},
}

local function fonts()
  return G and G.fonts
end

-- Metriche del font (righe vuote sopra le maiuscole e altezza delle maiuscole).
function Widgets.metrics(font)
  local f = fonts()
  if f and font == f.big then return Font.BIG end
  return Font.SMALL
end

-- y da passare a print perché le maiuscole risultino centrate in [boxY, boxY+boxH).
function Widgets.textY(font, boxY, boxH)
  local m = Widgets.metrics(font)
  return math.floor(boxY + (boxH - m.capH) / 2 - m.top + 0.5)
end

-- Testo con ombra. opts: color, font, align ("left"|"center"|"right"), width, shadow (default true), alpha.
function Widgets.text(str, x, y, opts)
  opts = opts or {}
  local lg = love.graphics
  local prev = lg.getFont()
  local font = opts.font or prev
  lg.setFont(font)
  local c = opts.color or P.text
  local a = opts.alpha or 1
  local align, width = opts.align or "left", opts.width
  if align ~= "left" and not width then
    local w = font:getWidth(str)
    if align == "center" then x = x - math.floor(w / 2) else x = x - w end
    align = "left"
  end
  local function out(px, py)
    if width then lg.printf(str, px, py, width, align) else lg.print(str, px, py) end
  end
  if opts.shadow ~= false then
    lg.setColor(P.ink[1], P.ink[2], P.ink[3], 0.85 * a)
    out(x + 1, y + 1)
  end
  lg.setColor(c[1], c[2], c[3], a)
  out(x, y)
  lg.setColor(1, 1, 1, 1)
  lg.setFont(prev)
end

-- Rettangolo pieno con gli angoli tondi (raggio r, 2.5 se non detto).
function Widgets.roundRect(x, y, w, h, r)
  r = math.min(r or 2.5, w / 2, h / 2)
  love.graphics.rectangle("fill", x, y, w, h, r, r, 6)
end

-- Conca scura dentro un pannello: raggruppa i valori.
function Widgets.well(x, y, w, h, r)
  local lg = love.graphics
  r = r or 3
  lg.setColor(1, 1, 1, 0.07); Widgets.roundRect(x, y + 0.75, w, h, r)
  lg.setColor(P.ink); Widgets.roundRect(x, y, w, h, r)
  lg.setColor(WELL); Widgets.roundRect(x + 0.5, y + 1, w - 1, h - 1.5, r - 0.5)
  lg.setColor(1, 1, 1, 1)
end

-- Insegna di legno con il titolo, centrata in (cx, cy).
function Widgets.sign(text, cx, cy, color)
  local lg, font = love.graphics, fonts().big
  local w, h = font:getWidth(text) + 30, 19
  local x, y = cx - w / 2, cy - h / 2
  lg.setColor(0, 0, 0, 0.4); Widgets.roundRect(x + 1, y + 2, w, h, 4)
  lg.setColor(P.ink); Widgets.roundRect(x, y, w, h, 4)
  lg.setColor(WOOD); Widgets.roundRect(x + 0.75, y + 0.75, w - 1.5, h - 1.5, 3.5)
  -- venature, filo di luce e bordo in ombra
  lg.setColor(P.shade(WOOD, 0.82))
  for i = 1, 4 do lg.rectangle("fill", x + 4 + (i * 13) % 9, y + 1.5 + i * 3.25, w - 12 - (i * 7) % 11, 0.5) end
  lg.setColor(P.mix(WOOD, P.white, 0.35)); lg.rectangle("fill", x + 4, y + 0.75, w - 8, 0.75)
  lg.setColor(P.shade(WOOD, 0.6)); lg.rectangle("fill", x + 4, y + h - 2.25, w - 8, 1.5)
  for _, nx in ipairs({x + 6, x + w - 6}) do
    lg.setColor(P.ink); lg.circle("fill", nx, cy, 1.75)
    lg.setColor(P.gold); lg.circle("fill", nx, cy, 1.25)
  end
  Widgets.text(text, cx, Widgets.textY(font, y, h - 0.5), {font = font, color = color or P.gold, align = "center"})
end

-- Ritratto di un avversario centrato in (x, y), in una cornice d'ottone.
function Widgets.portrait(img, x, y)
  local lg = love.graphics
  lg.setColor(0, 0, 0, 0.4); Widgets.roundRect(x - 13.5, y - 12.5, 29, 29, 3)
  lg.setColor(P.ink); Widgets.roundRect(x - 14.5, y - 14.5, 29, 29, 3)
  lg.setColor(BRASS); Widgets.roundRect(x - 13.75, y - 13.75, 27.5, 27.5, 2.5)
  lg.setColor(P.mix(BRASS, P.white, 0.45)); lg.rectangle("fill", x - 11.5, y - 13.75, 23, 0.5)
  lg.setColor(P.shade(BRASS, 0.6)); lg.rectangle("fill", x - 11.5, y + 13.25, 23, 0.5)
  lg.setColor(P.ink); Widgets.roundRect(x - 12.5, y - 12.5, 25, 25, 1)
  lg.setColor(1, 1, 1, 1)
  lg.draw(img, x - 12, y - 12)
end

-- Scala con cui un testo grande sta in maxw senza superare max, a quarti.
function Widgets.fitScale(font, text, maxw, max)
  local w = font:getWidth(text)
  return math.max(0.5, math.min(max, math.floor(maxw / math.max(1, w) * 4) / 4))
end

-- Riquadro con etichetta e valore grande centrato. opts: color, scale (massima),
-- pulse (0..1, ingrandisce il valore), icon (disegnata a sinistra del valore).
function Widgets.stat(x, y, w, h, label, value, opts)
  opts = opts or {}
  local lg, F = love.graphics, fonts()
  Widgets.well(x, y, w, h)
  -- un'etichetta troppo lunga si rimpicciolisce quanto basta
  local lk = math.min(1, (w - 4) / math.max(1, F.small:getWidth(label)))
  lg.push()
  lg.translate(x + w / 2, y + 3); lg.scale(lk, lk)
  Widgets.text(label, 0, 0, {font = F.small, color = P.textDim, align = "center"})
  lg.pop()
  local iw = opts.icon and opts.icon:getWidth() + 3 or 0
  local k = Widgets.fitScale(F.big, value, w - 8 - iw, opts.scale or 1)
  local cy = y + 11 + (h - 12) / 2
  local tw = F.big:getWidth(value) * k + iw
  lg.push()
  lg.translate(x + w / 2, cy); lg.scale(1 + (opts.pulse or 0) * 0.25)
  if opts.icon then
    lg.setColor(1, 1, 1, 1)
    lg.draw(opts.icon, -tw / 2, -opts.icon:getHeight() / 2)
  end
  lg.translate(iw / 2, 0); lg.scale(k, k)
  Widgets.text(value, 0, -6.5, {font = F.big, color = opts.color or P.white, align = "center"})
  lg.pop()
  lg.setColor(1, 1, 1, 1)
end

-- Riquadro delle vite: etichetta e cuori, cinque per riga.
Widgets.HEART_K, Widgets.HEART_DX, Widgets.HEART_DY = 1.5, 15, 13
function Widgets.heartPos(x, y, w, i)
  local col, row = (i - 1) % 5, math.floor((i - 1) / 5)
  return x + w / 2 - 2.5 * Widgets.HEART_DX + 0.75 + col * Widgets.HEART_DX, y + 12 + row * Widgets.HEART_DY
end
function Widgets.livesHeight(slots) return 14 + math.ceil(slots / 5) * Widgets.HEART_DY end
-- matto: la prima vita è quella del matto.
function Widgets.lives(x, y, w, label, lives, slots, matto)
  local S, k = G.sprites, Widgets.HEART_K
  Widgets.well(x, y, w, Widgets.livesHeight(slots))
  Widgets.text(label, x + w / 2, y + 3, {font = fonts().small, color = P.textDim, align = "center"})
  love.graphics.setColor(1, 1, 1, 1)
  for i = 1, slots do
    local hx, hy = Widgets.heartPos(x, y, w, i)
    love.graphics.draw(i > lives and S.heartEmpty or (matto and i == 1) and S.heartFool or S.heart, hx, hy, 0, k, k)
  end
end

-- Posto vuoto per una carta o un jolly: sagoma scura con bordo tratteggiato.
function Widgets.slot(x, y, w, h)
  local lg = love.graphics
  lg.setColor(0, 0, 0, 0.26); Widgets.roundRect(x, y, w, h, 2.75)
  lg.setColor(1, 1, 1, 0.22)
  local d, g = 3, 2.5
  local function dash(n, f) local i = 4; while i < n - 4 do f(i, math.min(d, n - 4 - i)); i = i + d + g end end
  dash(w, function(i, l) lg.rectangle("fill", x + i, y + 1, l, 0.75); lg.rectangle("fill", x + i, y + h - 1.75, l, 0.75) end)
  dash(h, function(i, l) lg.rectangle("fill", x + 1, y + i, 0.75, l); lg.rectangle("fill", x + w - 1.75, y + i, 0.75, l) end)
  lg.setColor(1, 1, 1, 1)
end

local PANELS = {
  dark  = {fill = P.hex("2b2638"), edge = P.panelEdge, frame = "wood"},
  light = {fill = P.cream, edge = P.creamDark},
  boss  = {fill = P.hex("5a1c30"), edge = P.red, frame = "red"},
  gold  = {fill = P.hex("2b2638"), edge = P.gold, frame = "gold"},
}

-- Pannello. Quelli grandi sono lavagne con la cornice, i piccoli targhette.
function Widgets.panel(x, y, w, h, style)
  local s = PANELS[style or "dark"] or PANELS.dark
  local lg = love.graphics
  local frames = G and G.sprites and G.sprites.frame
  if s.frame and frames and w >= 90 and h >= 60 then
    lg.setColor(0, 0, 0, 0.40); Widgets.roundRect(x + 2, y + 3, w, h, 4.5)
    lg.setColor(1, 1, 1, 1)
    Frames.draw(frames[s.frame], x, y, w, h)
    return
  end
  lg.setColor(0, 0, 0, 0.40); Widgets.roundRect(x + 1.25, y + 2, w, h, 3)
  lg.setColor(P.ink); Widgets.roundRect(x, y, w, h, 3)
  lg.setColor(s.edge); Widgets.roundRect(x + 0.75, y + 0.75, w - 1.5, h - 1.5, 2.5)
  lg.setColor(P.shade(s.edge, 0.7)); lg.rectangle("fill", x + 3, y + h - 1.5, w - 6, 0.75)
  lg.setColor(s.fill); Widgets.roundRect(x + 1.75, y + 1.75, w - 3.5, h - 3.5, 1.75)
  lg.setColor(1, 1, 1, 0.08); lg.rectangle("fill", x + 3, y + 2, w - 6, 0.75)
  lg.setColor(1, 1, 1, 1)
end

---------------------------------------------------------------- pulsanti

-- Il testo di un pulsante può essere fisso (label), una chiave da tradurre
-- (tkey, con tvars) o una funzione (labelFn): gli ultimi due seguono la
-- lingua anche se cambia mentre il pulsante esiste già.
function Widgets.button(o)
  local b = {x = o.x, y = o.y, w = o.w, h = o.h, label = o.label, onClick = o.onClick,
             tkey = o.tkey, tvars = o.tvars, labelFn = o.labelFn,
             enabled = o.enabled ~= false, visible = o.visible ~= false, style = o.style or "primary",
             font = o.font, hover = false, press = 0, key = o.key}
  return b
end

function Widgets.label(b)
  if b.labelFn then return b.labelFn() end
  if b.tkey then return I18n.t(b.tkey, b.tvars) end
  return b.label or ""
end

function Widgets.hit(b, x, y)
  return x >= b.x and x < b.x + b.w and y >= b.y and y < b.y + b.h
end

function Widgets.updateButtons(list, x, y)
  for _, b in ipairs(list) do
    local h = b.visible ~= false and Widgets.hit(b, x, y)
    if h and not b.hover and b.enabled ~= false then Sfx.play("hover") end
    if (h and true or false) ~= (b.hover and true or false) then
      local tw = G and G.tween
      if tw then tw:to(b, 0.12, {hk = h and 1 or 0}, "quadOut") else b.hk = h and 1 or 0 end
    end
    b.hover = h
  end
end

function Widgets.click(b)
  Sfx.play("click")
  local tw = G and G.tween
  if tw then
    b.press = 1
    tw:to(b, 0.25, {press = 0}, "backOut")
  end
  if b.onClick then b.onClick(b) end
end

function Widgets.pressButtons(list, x, y)
  for _, b in ipairs(list) do
    if b.visible ~= false and b.enabled ~= false and Widgets.hit(b, x, y) then
      Widgets.click(b)
      return true
    end
  end
  return false
end

-- Faccia del tasto com'è disegnata ora: y e altezza. Sale col mouse sopra e
-- scende quando è premuto; sotto resta lo spessore.
function Widgets.buttonFace(b)
  local hk = b.enabled ~= false and (b.hk or (b.hover and 1 or 0)) or 0
  local lip = b.h >= 16 and 2.5 or 2
  local press = math.max(-0.5, math.min(1, b.press or 0))
  return math.floor((b.y - hk + press * lip) * 4 + 0.5) / 4, b.h - lip
end

function Widgets.drawButton(b)
  if b.visible == false then return end
  local lg = love.graphics
  local style = STYLES[b.style] or STYLES.primary
  local on = b.enabled ~= false
  local hk = on and (b.hk or (b.hover and 1 or 0)) or 0
  local fill = on and P.mix(style.fill, P.white, 0.14 * hk) or P.hex("474057")
  local x, w, h = b.x, b.w, b.h

  local y, fh = Widgets.buttonFace(b)
  local r = math.min(3.5, fh / 3)
  lg.setColor(0, 0, 0, 0.42); Widgets.roundRect(x + 0.75, b.y + 2, w, h, r)
  lg.setColor(P.ink); Widgets.roundRect(x, y, w, b.y + h - y, r)
  lg.setColor(P.shade(fill, 0.56)); Widgets.roundRect(x + 0.75, y + 0.75, w - 1.5, b.y + h - y - 1.5, r - 0.5)
  lg.setColor(fill); Widgets.roundRect(x + 0.75, y + 0.75, w - 1.5, fh - 1, r - 0.5)
  lg.setColor(P.mix(fill, P.white, 0.40)); lg.rectangle("fill", x + r, y + 0.75, w - r * 2, 0.75)
  lg.setColor(1, 1, 1, 0.07); lg.rectangle("fill", x + 1.5, y + 1.5, w - 3, (fh - 2) * 0.45)
  local f = fonts()
  local font = b.font or (f and f.small) or lg.getFont()
  local tc = on and style.text or P.textDim
  local label = Widgets.label(b)
  Widgets.text(label, x + math.floor(w / 2), Widgets.textY(font, y, fh),
    {font = font, color = tc, align = "center", shadow = (tc ~= P.ink)})
  -- nel giro di screenshot si annotano i testi che escono dal pulsante
  if G and G.mode == "screenshot" and font:getWidth(label) > w - 4 then
    G.overflow = G.overflow or {}
    G.overflow[label] = true
  end
end

function Widgets.drawButtons(list)
  for _, b in ipairs(list) do Widgets.drawButton(b) end
end

---------------------------------------------------------------- tooltip

-- Posizione del riquadro w×h vicino al punto (x, y), sempre dentro lo schermo.
-- Sul PC accanto al puntatore; su telefono sopra il dito, che altrimenti lo copre.
function Widgets.tooltipBox(x, y, w, h)
  if Platform.mobile() and y - 12 - h >= 2 then
    return math.max(2, math.min(SCREEN_W - 2 - w, x - math.floor(w / 2))), y - 12 - h
  end
  local bx, by = x + 8, y + 8
  if bx + w > SCREEN_W - 2 then bx = x - 8 - w end
  if by + h > SCREEN_H - 2 then by = y - 8 - h end
  bx = math.max(2, math.min(SCREEN_W - 2 - w, bx))
  by = math.max(2, math.min(SCREEN_H - 2 - h, by))
  return bx, by
end

function Widgets.tooltip(text, x, y, opts)
  opts = opts or {}
  local f = fonts()
  local font = (f and f.small) or love.graphics.getFont()
  local maxW = opts.width or 150
  local width, lines = font:getWrap(text, maxW)
  local lh = font:getHeight() + 1
  local w, h = width + 10, #lines * lh + 6
  local bx, by = Widgets.tooltipBox(x, y, w, h)
  Widgets.panel(bx, by, w, h, opts.style or "dark")
  for i, line in ipairs(lines) do
    Widgets.text(line, bx + 5, by + 2 + (i - 1) * lh, {font = font, color = opts.color or P.text})
  end
end

-- Velo scuro su tutto lo schermo (sotto le finestre).
function Widgets.dim(alpha)
  love.graphics.setColor(P.black[1], P.black[2], P.black[3], alpha or 0.6)
  love.graphics.rectangle("fill", -60, -40, SCREEN_W + 120, SCREEN_H + 80)
  love.graphics.setColor(1, 1, 1, 1)
end

---------------------------------------------------------------- campo di testo

local Field = {}
Field.__index = Field

-- o: x, y, w, h, text, max (caratteri), hint, clean(testo) → testo ammesso,
-- onChange(testo), onSubmit(testo), font.
function Widgets.field(o)
  return setmetatable({x = o.x, y = o.y, w = o.w, h = o.h, value = o.text or "", max = o.max or 40, hint = o.hint,
    clean = o.clean, onChange = o.onChange, onSubmit = o.onSubmit, font = o.font, focus = false, visible = true, blink = 0}, Field)
end

local function chars(s)
  local n = 0
  for _ in s:gmatch("[%z\1-\127\194-\244][\128-\191]*") do n = n + 1 end
  return n
end

function Field:set(text)
  text = self.clean and self.clean(text) or text
  while chars(text) > self.max do text = text:gsub("[%z\1-\127\194-\244][\128-\191]*$", "", 1) end
  if text == self.value then return end
  self.value, self.blink = text, 0
  if self.onChange then self.onChange(text) end
end

-- Prende o lascia il cursore. Su telefono apre e chiude la tastiera a schermo:
-- la chiude solo il campo che l'aveva aperta (passando da un campo all'altro
-- resta aperta).
local keyboardOwner = nil
function Field:setFocus(on)
  on = (on and self.visible) and true or false
  self.blink = 0
  if on == self.focus then return end
  self.focus = on
  if not Platform.mobile() or not (love.keyboard and love.keyboard.setTextInput) then return end
  if on then
    keyboardOwner = self
    love.keyboard.setTextInput(true)
  elseif keyboardOwner == self then
    keyboardOwner = nil
    love.keyboard.setTextInput(false)
  end
end

-- Un clic dentro prende il cursore, fuori lo lascia.
function Field:press(x, y)
  self:setFocus(x >= self.x and x < self.x + self.w and y >= self.y and y < self.y + self.h)
  self.blink = 0
  return self.focus
end

function Field:text(t) if self.focus then self:set(self.value .. t) end end

function Field:key(k, ctrl)
  if not self.focus then return false end
  if k == "backspace" then
    self:set((self.value:gsub("[%z\1-\127\194-\244][\128-\191]*$", "", 1)))
  elseif k == "v" and ctrl then
    self:set(self.value .. (love.system.getClipboardText() or ""):gsub("[\r\n].*", ""))
  elseif k == "return" or k == "kpenter" then
    if self.onSubmit then self.onSubmit(self.value) end
  elseif k == "escape" then
    self:setFocus(false)
  else
    return false
  end
  return true
end

function Field:draw(dt)
  if not self.visible then return end
  local lg, font = love.graphics, self.font or fonts().small
  self.blink = self.blink + (dt or 1 / 60)
  lg.setColor(P.ink); Widgets.roundRect(self.x, self.y, self.w, self.h, 3)
  lg.setColor(self.focus and P.gold or P.panelEdge); Widgets.roundRect(self.x + 0.75, self.y + 0.75, self.w - 1.5, self.h - 1.5, 2.5)
  lg.setColor(WELL); Widgets.roundRect(self.x + 1.75, self.y + 1.75, self.w - 3.5, self.h - 3.5, 2)
  local ty = Widgets.textY(font, self.y, self.h)
  local empty = self.value == ""
  -- un testo più lungo del campo scorre: si vede la fine
  local shown, maxw = self.value, self.w - 12
  while font:getWidth(shown) > maxw do shown = shown:gsub("^[%z\1-\127\194-\244][\128-\191]*", "", 1) end
  if empty and self.hint and not self.focus then
    Widgets.text(self.hint, self.x + 6, ty, {font = font, color = P.textDim, shadow = false})
  else
    Widgets.text(shown, self.x + 6, ty, {font = font, color = P.white})
  end
  if self.focus and self.blink % 1 < 0.55 then
    local m = Widgets.metrics(font)
    lg.setColor(P.gold); lg.rectangle("fill", self.x + 6.5 + (shown ~= "" and font:getWidth(shown) + 1 or 0), ty + m.top - 1, 1, m.capH + 2)
    lg.setColor(1, 1, 1, 1)
  end
end

-- Su telefono la tastiera a schermo copre la metà bassa: mentre si scrive,
-- il campo si vede anche in alto, più grande, sopra la tastiera.
function Widgets.typing()
  local f = keyboardOwner
  if f and f.focus and f.visible and Platform.mobile() then return f end
  return nil
end

function Widgets.typingBox() return 90, 6, 300, 20 end

function Widgets.drawTyping()
  local f = Widgets.typing()
  if not f then return end
  local x, y, w, h = Widgets.typingBox()
  Widgets.panel(x - 6, y - 5, w + 12, h + 10, "dark")
  local saved = {f.x, f.y, f.w, f.h, f.font}
  f.x, f.y, f.w, f.h, f.font = x, y, w, h, fonts() and fonts().big or f.font
  f:draw(0)
  f.x, f.y, f.w, f.h, f.font = saved[1], saved[2], saved[3], saved[4], saved[5]
end

return Widgets

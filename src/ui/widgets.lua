-- Widget in pixel art: pulsanti, pannelli, testo con ombra, tooltip.
local P = require("src.gfx.palette")
local Font = require("src.gfx.font")
local Sfx = require("src.audio.sfx")
local I18n = require("src.i18n")

local Widgets = {}

local SCREEN_W, SCREEN_H = 480, 270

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

-- Rettangolo con angoli smussati (1 pixel).
function Widgets.roundRect(x, y, w, h)
  local lg = love.graphics
  lg.rectangle("fill", x + 1, y, w - 2, h)
  lg.rectangle("fill", x, y + 1, w, h - 2)
end

local PANELS = {
  dark  = {fill = P.panel, edge = P.panelEdge, alpha = 0.95},
  light = {fill = P.cream, edge = P.creamDark, alpha = 1},
  boss  = {fill = P.mix(P.redDark, P.ink, 0.4), edge = P.red, alpha = 0.97},
  gold  = {fill = P.panel, edge = P.gold, alpha = 0.97},
}

function Widgets.panel(x, y, w, h, style)
  local s = PANELS[style or "dark"] or PANELS.dark
  local lg = love.graphics
  lg.setColor(0, 0, 0, 0.35)
  Widgets.roundRect(x + 2, y + 2, w, h)
  lg.setColor(P.ink)
  Widgets.roundRect(x, y, w, h)
  lg.setColor(s.edge[1], s.edge[2], s.edge[3], s.alpha)
  lg.rectangle("fill", x + 1, y + 1, w - 2, h - 2)
  lg.setColor(s.fill[1], s.fill[2], s.fill[3], s.alpha)
  lg.rectangle("fill", x + 2, y + 2, w - 4, h - 4)
  lg.setColor(1, 1, 1, 0.06)
  lg.rectangle("fill", x + 2, y + 2, w - 4, 1)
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

function Widgets.drawButton(b)
  if b.visible == false then return end
  local lg = love.graphics
  local style = STYLES[b.style] or STYLES.primary
  local on = b.enabled ~= false
  local hk = on and (b.hk or (b.hover and 1 or 0)) or 0
  local fill = on and P.mix(style.fill, P.white, 0.12 * hk) or P.panelLight
  local x, w, h = b.x, b.w, b.h
  -- posizione arrotondata al mezzo pixel (il canvas ha densità 2)
  local y = math.floor((b.y - hk * 1.5 + (b.press or 0) * 2) * 2 + 0.5) / 2
  lg.setColor(0, 0, 0, 0.45)
  Widgets.roundRect(b.x + 1, b.y + 2, w, h)
  lg.setColor(P.ink)
  Widgets.roundRect(x, y, w, h)
  lg.setColor(fill)
  lg.rectangle("fill", x + 1, y + 1, w - 2, h - 2)
  lg.setColor(P.shade(fill, 1.25))
  lg.rectangle("fill", x + 1, y + 1, w - 2, 1)
  lg.setColor(P.shade(fill, 0.72))
  lg.rectangle("fill", x + 1, y + h - 2, w - 2, 1)
  local f = fonts()
  local font = b.font or (f and f.small) or lg.getFont()
  local tc = on and style.text or P.textDim
  local label = Widgets.label(b)
  Widgets.text(label, x + math.floor(w / 2), Widgets.textY(font, y, h),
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
function Widgets.tooltipBox(x, y, w, h)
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

return Widgets

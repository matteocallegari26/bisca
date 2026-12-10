-- Carte da gioco in alta definizione: 136x208 pixel reali (34x52 logici).
local P = require("src.gfx.palette")
local Ink = require("src.gfx.ink")
local Font = require("src.gfx.font")
local Suits = require("src.gfx.suits")
local Figures = require("src.gfx.figures")

local CardsArt = {}

local W, H = 136, 208
CardsArt.W, CardsArt.H = W, H

local INK = P.ink
local PAPER = P.hex("f7eeda")   -- carta: più chiara della crema dei pannelli
local floor = math.floor
local LABEL = {"1", "2", "3", "4", "5", "6", "7", "C", "F", "R"}
local CXC, CYC = W / 2, H / 2

local function hash(x, y)
  local n = math.sin(x * 12.9898 + y * 78.233) * 43758.5453
  return n - floor(n)
end

---------------------------------------------------------------- corpo

-- Cartoncino w x h: bordo scuro, spigoli tondi, spessore in luce e in ombra,
-- fibra della carta. Restituisce la tela e la maschera dell'interno.
function CardsArt.body(w, h, fill, opts)
  opts = opts or {}
  local c = Ink.new(w, h, 1)
  local r = opts.radius or 11
  c:paint(c:mask():rrect(0, 0, w, h, r), INK)
  local m = c:mask():rrect(3, 3, w - 6, h - 6, r - 3)
  local t = {base = fill, lite = P.mix(fill, P.white, 0.75), dark = P.mix(P.shade(fill, 0.80), P.hex("5a3a52"), 0.12), deep = P.shade(fill, 0.66), hi = P.white, line = INK}
  c:fill(m, t, {ol = 0, sh = 3, hl = 2})
  if opts.grain ~= false then
    c:tint(m, function(r8, g8, b8, x, y)
      -- fibre lunghe e macchie larghe, come una stampa vecchia
      local n = hash(floor(x / 3), y) * 0.6 + hash(x, floor(y / 3)) * 0.4
      local patch = math.sin(x * 0.07 + math.sin(y * 0.05) * 2) * math.sin(y * 0.06 + 1)
      local k = 1 - (n > 0.80 and 0.035 or 0) - (patch > 0.45 and 0.016 or 0)
      return r8 * k, g8 * k, b8 * k
    end)
  end
  return c, m
end

local function rotate180(src)
  local w, h = src:getWidth(), src:getHeight()
  local out = love.image.newImageData(w, h)
  for y = 0, h - 1 do
    for x = 0, w - 1 do out:setPixel(w - 1 - x, h - 1 - y, src:getPixel(x, y)) end
  end
  return out
end

-- Indice d'angolo: valore grande e, per le figure, il seme sotto.
local function index(card)
  local sc = P.suit[card.suit]
  local g = Font.hdGlyph(Font.BIG, LABEL[card.rank], 4)
  local gw, top = g:getWidth(), Font.BIG.top * 4
  local court = card.rank >= 8
  local iw, ih = math.max(gw, 22), 29 + (court and 24 or 0)
  local out = love.image.newImageData(iw, ih)
  local ox = floor((iw - gw) / 2)
  local light = P.mix(sc.dark, PAPER, 0.55)
  for pass = 1, 2 do
    for y = top, g:getHeight() - 1 do
      for x = 0, gw - 1 do
        if select(4, g:getPixel(x, y)) > 0 then
          local yy = y - top + (pass == 1 and 1 or 0)
          local col = pass == 1 and light or (y - top > 15 and P.shade(sc.dark, 0.84) or sc.dark)
          if yy < ih then out:setPixel(ox + x, yy, col[1], col[2], col[3], 1) end
        end
      end
    end
  end
  if court then out:paste(Suits.image(card.suit, 22), floor((iw - 22) / 2), 31, 0, 0, 22, 22) end
  return out
end

local function corners(c, card, x, y)
  local idx = index(card)
  c:blit(idx, x, y)
  c:blit(rotate180(idx), W - x - idx:getWidth(), H - y - idx:getHeight())
end

local function stamp(c, img, cx, cy, shade)
  local x, y = floor(cx - img:getWidth() / 2 + 0.5), floor(cy - img:getHeight() / 2 + 0.5)
  c:blit(img, x + 2, y + 2, shade or 0.80)
  c:blit(img, x, y)
end

---------------------------------------------------------------- semi

local L2, R2 = 46, 90
local LAYOUT = {
  [2] = {size = 52, {CXC, 58}, {CXC, 150}},
  [3] = {size = 46, {CXC, 42}, {CXC, 104}, {CXC, 166}},
  [4] = {size = 42, {L2, 60}, {R2, 60}, {L2, 148}, {R2, 148}},
  [5] = {size = 40, {L2, 56}, {R2, 56}, {CXC, 104}, {L2, 152}, {R2, 152}},
  [6] = {size = 38, {L2, 57}, {R2, 57}, {L2, 104}, {R2, 104}, {L2, 151}, {R2, 151}},
  [7] = {size = 36, {42, 53}, {94, 53}, {CXC, 78}, {42, 104}, {94, 104}, {42, 155}, {94, 155}},
}

-- Filetto a stampa: si interrompe agli angoli, dove stanno gli indici.
local function frameLine(c, inset, col)
  local a, x1, y1 = inset + 0.5, W - inset - 0.5, H - inset - 0.5
  local function go(pts) c:stroke(pts, 1, col, {straight = true}) end
  go({38, a, x1 - 4, a, x1, a + 4, x1, y1 - 44}); go({W - 38, y1, a + 4, y1, a, y1 - 4, a, a + 44})
  c:paint(c:mask():ell(38, a, 1.6):ell(x1, y1 - 44, 1.6):ell(W - 38, y1, 1.6):ell(a, a + 44, 1.6), col)
end

-- Asso: il seme a grandezza piena su una raggiera, con due girali.
local function ace(c, card)
  local sc = P.suit[card.suit]
  local soft, mid = P.mix(PAPER, sc.light, 0.30), P.mix(PAPER, sc.main, 0.34)
  local rays = c:mask()
  for i = 0, 23 do
    local a = i * math.pi / 12
    local r1 = i % 2 == 0 and 62 or 54
    local da = 0.075
    rays:poly({CXC + math.cos(a - da) * 30, CYC + math.sin(a - da) * 30, CXC + math.cos(a) * r1, CYC + math.sin(a) * r1, CXC + math.cos(a + da) * 30, CYC + math.sin(a + da) * 30})
  end
  c:paint(rays, mid)
  c:paint(c:mask():ell(CXC, CYC, 50), PAPER)
  c:paint(c:mask():ell(CXC, CYC, 48), soft)
  c:paint(c:mask():ell(CXC, CYC, 44), P.mix(PAPER, sc.light, 0.16))
  for i = 0, 35 do
    local a = i * math.pi / 18
    c:paint(c:mask():ell(CXC + math.cos(a) * 46, CYC + math.sin(a) * 46, 1), mid)
  end
  -- girali sopra e sotto
  for _, d in ipairs({1, -1}) do
    for _, s in ipairs({-1, 1}) do
      local X = function(v) return CXC + s * v end
      local Y = function(v) return CYC + d * v end
      c:stroke({X(0), Y(82), X(12), Y(78), X(26), Y(80), X(32), Y(73), X(25), Y(69), X(21), Y(74)}, 2, sc.dark, {w1 = 1.2})
      c:stroke({X(4), Y(84), X(16), Y(87), X(26), Y(86)}, 1.6, sc.dark, {w1 = 0.8})
      c:paint(c:mask():ell(X(37), Y(80), 2), sc.main)
    end
    c:paint(c:mask():poly({CXC, CYC + d * 74, CXC + 5, CYC + d * 81, CXC, CYC + d * 88, CXC - 5, CYC + d * 81}), sc.main)
  end
  local art = Suits.art(card.suit)
  stamp(c, art, CXC, CYC, 0.74)
end

-- Figura: fondo colorato a raggiera, pavimento, filetto doppio.
local function court(c, card)
  local sc = P.suit[card.suit]
  local box = c:mask():rrect(8, 8, W - 16, H - 16, 5)
  local a, b = P.mix(PAPER, sc.light, 0.62), P.mix(PAPER, sc.light, 0.38)
  c:fill(box, {base = a, dark = a, deep = a, lite = a, hi = b, line = sc.dark}, {ol = 1, flat = true, tex = function(x, y)
    if y > 184 then
      -- mattonelle in prospettiva
      local row = floor((y - 184) / 5)
      local u = (x - CXC) / (1 + (y - 184) * 0.02)
      if (floor(u / 12) + row) % 2 == 0 then return P.mix(sc.dark, PAPER, 0.45) end
      return P.mix(sc.dark, PAPER, 0.62)
    end
    local ang = math.atan2(y - 74, x - CXC)
    local seg = floor((ang + math.pi) / (math.pi / 12))
    local d = math.sqrt((x - CXC) ^ 2 + (y - 74) ^ 2)
    if seg % 2 == 0 then return b end
    if d > 78 and (floor(x) + floor(y)) % 2 == 0 then return P.mix(a, sc.light, 0.4) end
    return a
  end})
  c:stroke({8, 184, W - 8, 184}, 1.2, sc.dark, {straight = true})
  -- ombra a terra
  c:tint(c:mask():ell(CXC, 188, 42, 6), function(r, g, b2, x, y)
    if (x + y) % 2 == 0 then return r * 0.62, g * 0.58, b2 * 0.66 end
    return r * 0.78, g * 0.75, b2 * 0.80
  end, box)
  Figures.draw(c, card.rank, card.suit, card.rank == 8 and 18 or 17, 13)
  -- linguette degli indici
  for _, s in ipairs({0, 1}) do
    local tab = s == 0 and c:mask():poly({4, 4, 33, 4, 33, 58, 27, 64, 4, 64}) or c:mask():poly({W - 4, H - 4, W - 33, H - 4, W - 33, H - 58, W - 27, H - 64, W - 4, H - 64})
    local clip = c:mask():rrect(5, 5, W - 10, H - 10, 7)
    c:paint(tab, PAPER, clip)
    local pts = s == 0 and {33, 8, 33, 58, 27, 64, 8, 64} or {W - 33, H - 8, W - 33, H - 58, W - 27, H - 64, W - 8, H - 64}
    c:stroke(pts, 1.4, sc.dark, {straight = true})
  end
end

function CardsArt.face(card)
  local c = CardsArt.body(W, H, PAPER)
  local sc = P.suit[card.suit]
  if card.rank >= 8 then
    court(c, card)
    corners(c, card, 8, 9)
    return c.data
  end
  frameLine(c, 8, P.mix(PAPER, sc.dark, 0.45))
  if card.rank == 1 then
    ace(c, card)
  else
    local l = LAYOUT[card.rank]
    local size = floor(l.size * (card.suit == 4 and 0.88 or (card.suit == 3 and 1.04 or 1)) + 0.5)
    local pip = Suits.image(card.suit, size)
    for _, p in ipairs(l) do stamp(c, pip, p[1], p[2]) end
  end
  corners(c, card, 9, 10)
  return c.data
end

---------------------------------------------------------------- dorso

function CardsArt.back()
  local red, dark = P.hex("a3283a"), P.hex("74182c")
  local c, m = CardsArt.body(W, H, PAPER)
  local field = c:mask():rrect(8, 8, W - 16, H - 16, 6)
  local lit = P.hex("c43c48")
  c:fill(field, red, {ol = 1.4, sh = 0, hl = 0, tex = function(x, y)
    -- losanghe con un fiore al centro
    local u, v = (x - CXC) / 12, (y - CYC) / 16
    local a, b = u + v, u - v
    local fa, fb = math.abs(a - floor(a + 0.5)), math.abs(b - floor(b + 0.5))
    if fa < 0.055 or fb < 0.055 then return P.gold end
    if fa < 0.10 or fb < 0.10 then return dark end
    local ca, cb = a - floor(a) - 0.5, b - floor(b) - 0.5
    local d = math.abs(ca) + math.abs(cb)
    if d < 0.09 then return P.gold elseif d < 0.22 and (math.abs(ca) < 0.05 or math.abs(cb) < 0.05) then return P.hex("e2806a") end
    if (floor(a) + floor(b)) % 2 == 0 then return lit end
    return red
  end})
  -- cornice
  local rim = c:mask():rrect(8, 8, W - 16, H - 16, 6); rim:cut():rrect(17, 17, W - 34, H - 34, 4)
  c:fill(rim, dark, {ol = 0, sh = 1, hl = 1})
  local line = c:mask():rrect(16, 16, W - 32, H - 32, 4); line:cut():rrect(18, 18, W - 36, H - 36, 3)
  c:paint(line, P.gold)
  for i = 0, 13 do for _, y in ipairs({12.5, H - 12.5}) do c:paint(c:mask():ell(17.5 + i * 7.77, y, 1.4), P.gold) end end
  for i = 0, 21 do for _, x in ipairs({12.5, W - 12.5}) do c:paint(c:mask():ell(x, 20.5 + i * 7.95, 1.4), P.gold) end end
  -- medaglione
  local function diamondish(rx, ry)
    local pts = {}
    for i = 0, 63 do
      local a = i / 64 * 2 * math.pi
      local k = 1 + 0.055 * math.cos(a * 8)
      pts[#pts + 1] = CXC + math.cos(a) * rx * k; pts[#pts + 1] = CYC + math.sin(a) * ry * k
    end
    return c:mask():poly(pts)
  end
  c:fill(diamondish(43, 54), P.gold, {ol = 2, sh = 3, hl = 2})
  c:fill(c:mask():ell(CXC, CYC, 37, 47), dark, {ol = 1.6, sh = 0, hl = 0})
  c:fill(c:mask():ell(CXC, CYC, 33, 43), P.hex("b5303f"), {ol = 0, sh = 0, hl = 0, tex = function(x, y)
    local ang = math.atan2(y - CYC, x - CXC)
    if floor((ang + math.pi) / (math.pi / 16)) % 2 == 0 then return P.hex("9b2638") end
    return "base"
  end})
  for i = 0, 27 do
    local a = i / 28 * 2 * math.pi
    c:paint(c:mask():ell(CXC + math.cos(a) * 35, CYC + math.sin(a) * 45, 1.3), P.gold)
  end
  -- la B di Bisca
  local g = Font.hdGlyph(Font.BIG, "B", 9)
  local gw, top = g:getWidth(), Font.BIG.top * 9
  local x0, y0 = floor(CXC - gw / 2), floor(CYC - Font.BIG.capH * 9 / 2)
  local glyph = c:mask()
  for y = top, g:getHeight() - 1 do
    for x = 0, gw - 1 do
      if select(4, g:getPixel(x, y)) > 0 then glyph.m[(y0 + y - top) * W + x0 + x] = 1 end
    end
  end
  glyph:touch(x0, y0, x0 + gw, y0 + Font.BIG.capH * 9)
  c:fill(glyph, P.gold, {ol = 3, sh = 3, deep = 1.2, hl = 2})
  for i, p in ipairs({{30, 31}, {W - 30, 31}, {30, H - 31}, {W - 30, H - 31}}) do
    c:fill(c:mask():ell(p[1], p[2], 12.5), PAPER, {ol = 1.6, sh = 2, hl = 1})
    c:blit(Suits.image(i, 19), floor(p[1] - 9.5), floor(p[2] - 9.5))
  end
  return c.data, m
end

return CardsArt

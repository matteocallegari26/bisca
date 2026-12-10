-- Icone dei semi dalle immagini dell'utente (assets/semi): sfondo tolto,
-- pixel originali recuperati, poi ridotte o ruotate alla misura che serve.
local P = require("src.gfx.palette")
local Raster = require("src.gfx.raster")
local Ink = require("src.gfx.ink")
local ffi = require("ffi")

local floor = math.floor

local Suits = {}

local FILES = {"bastoni", "spade", "coppe", "denari"}
local CELL = 8   -- le immagini 1024x1024 hanno pixel grandi 8x8

-- Toglie lo sfondo (trasparente o bianco) collegato ai bordi e ritaglia
-- l'immagine sul contenuto. Il bianco interno al disegno resta.
function Suits.clean(img)
  local w, h = img:getWidth(), img:getHeight()
  local out = img:clone()
  local p = ffi.cast("uint8_t*", out:getFFIPointer())
  local function isBg(i)
    local o = i * 4
    return p[o + 3] < 26 or (p[o] > 235 and p[o + 1] > 235 and p[o + 2] > 235)
  end
  local seen = ffi.new("uint8_t[?]", w * h)
  local queue, qn = {}, 0
  local function push(i)
    if seen[i] == 0 and isBg(i) then seen[i] = 1; qn = qn + 1; queue[qn] = i end
  end
  for x = 0, w - 1 do push(x); push((h - 1) * w + x) end
  for y = 0, h - 1 do push(y * w); push(y * w + w - 1) end
  local head = 1
  while head <= qn do
    local i = queue[head]; head = head + 1
    p[i * 4 + 3] = 0
    local x, y = i % w, floor(i / w)
    if x > 0 then push(i - 1) end
    if x < w - 1 then push(i + 1) end
    if y > 0 then push(i - w) end
    if y < h - 1 then push(i + w) end
  end
  local x0, y0, x1, y1 = w, h, -1, -1
  for y = 0, h - 1 do
    for x = 0, w - 1 do
      local o = (y * w + x) * 4
      if p[o + 3] < 26 then p[o + 3] = 0
      else
        if x < x0 then x0 = x end
        if x > x1 then x1 = x end
        if y < y0 then y0 = y end
        if y > y1 then y1 = y end
      end
    end
  end
  if x1 < 0 then return out end
  local crop = love.image.newImageData(x1 - x0 + 1, y1 - y0 + 1)
  crop:paste(out, 0, 0, x0, y0, x1 - x0 + 1, y1 - y0 + 1)
  return crop
end

-- Riporta un'immagine ingrandita a blocchi alla sua griglia: un pixel per
-- cella, preso al centro. Immagini piccole restano come sono.
function Suits.native(img, cell)
  local w, h = img:getWidth(), img:getHeight()
  if w < cell * 16 or h < cell * 16 then return img end
  local ow, oh = floor(w / cell), floor(h / cell)
  local out = love.image.newImageData(ow, oh)
  for y = 0, oh - 1 do
    for x = 0, ow - 1 do
      out:setPixel(x, y, img:getPixel(x * cell + floor(cell / 2), y * cell + floor(cell / 2)))
    end
  end
  return out
end

-- Adatta un'immagine ritagliata in un quadrato size x size (centrata),
-- con bordi netti (alpha a soglia) per restare pixel art.
function Suits.fit(img, size)
  local w, h = img:getWidth(), img:getHeight()
  local s = math.min(size / w, size / h)
  local ow, oh = math.max(1, floor(w * s + 0.5)), math.max(1, floor(h * s + 0.5))
  local small = (ow == w and oh == h) and img or Raster.resampleData(img, 0, 0, w, h, ow, oh)
  local out = love.image.newImageData(size, size)
  local ox, oy = floor((size - ow) / 2), floor((size - oh) / 2)
  for y = 0, oh - 1 do
    for x = 0, ow - 1 do
      local r, g, b, a = small:getPixel(x, y)
      if a >= 0.45 then out:setPixel(ox + x, oy + y, r, g, b, 1) end
    end
  end
  return out
end

-- Disegno di riserva, se un'immagine manca.
local function fallback(s)
  local c = Ink.new(24, 24, 4)
  if s == 1 then
    c:fill(c:mask():line({4, 4, 20, 20}, 7, 3), P.brown, {ol = 0.8})
  elseif s == 2 then
    c:fill(c:mask():line({21, 3, 8, 16}, 2, 5), P.hex("b8c8d4"), {ol = 0.8})
    c:fill(c:mask():line({4, 12, 12, 20}, 2.4), P.gold, {ol = 0.8}); c:fill(c:mask():line({8, 16, 4, 20}, 2.4), P.brown, {ol = 0.8})
  elseif s == 3 then
    c:fill(c:mask():blob({5, 3, 19, 3, 18, 11, 13.5, 14, 13.5, 18, 18, 21, 6, 21, 10.5, 18, 10.5, 14, 6, 11}), P.gold, {ol = 0.8})
  else
    c:fill(c:mask():ell(12, 12, 10), P.gold, {ol = 0.8}); c:fill(c:mask():ell(12, 12, 5), P.red, {ol = 0.8})
  end
  return c.data
end

local art, fits = {}, {}

-- Il seme a un pixel per cella (circa 98 pixel di lato).
function Suits.art(s)
  if not art[s] then
    local ok, img = pcall(love.image.newImageData, "assets/semi/" .. FILES[s] .. ".png")
    art[s] = ok and Suits.native(Suits.clean(img), CELL) or fallback(s)
  end
  return art[s]
end

-- Icona del seme in un quadrato di lato size (pixel reali).
function Suits.image(s, size)
  local key = s .. ":" .. size
  if not fits[key] then fits[key] = Suits.fit(Suits.art(s), size) end
  return fits[key]
end

-- Seme scalato e ruotato di ang (radianti, senso orario): 3x3 campioni per
-- pixel, bordi netti. Restituisce un ImageData quadrato centrato sul seme.
function Suits.rotated(s, k, ang)
  local src = Suits.art(s)
  local w, h = src:getWidth(), src:getHeight()
  local R = math.ceil(math.sqrt(w * w + h * h) * k / 2) + 1
  local out = love.image.newImageData(R * 2, R * 2)
  local ca, sa = math.cos(-ang), math.sin(-ang)
  for y = 0, R * 2 - 1 do
    for x = 0, R * 2 - 1 do
      local ar, ag, ab, n = 0, 0, 0, 0
      for sy = 0, 2 do
        for sx = 0, 2 do
          local dx, dy = x + (sx + 0.5) / 3 - R, y + (sy + 0.5) / 3 - R
          local u, v = floor((dx * ca - dy * sa) / k + w / 2), floor((dx * sa + dy * ca) / k + h / 2)
          if u >= 0 and v >= 0 and u < w and v < h then
            local r, g, b, a = src:getPixel(u, v)
            if a > 0.5 then ar, ag, ab, n = ar + r, ag + g, ab + b, n + 1 end
          end
        end
      end
      if n >= 4 then out:setPixel(x, y, ar / n, ag / n, ab / n, 1) end
    end
  end
  return out
end

return Suits

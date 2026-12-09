-- Disegno su ImageData (funziona senza love.graphics, quindi anche nei test).
local Raster = {}
Raster.__index = Raster

local floor = math.floor
local ffi = require("ffi")

function Raster.new(w, h)
  return setmetatable({w = w, h = h, data = love.image.newImageData(w, h)}, Raster)
end

function Raster:set(x, y, c)
  if not c then return end
  x, y = floor(x), floor(y)
  if x < 0 or y < 0 or x >= self.w or y >= self.h then return end
  self.data:setPixel(x, y, c[1], c[2], c[3], c[4] or 1)
end

function Raster:clear(x, y)
  x, y = floor(x), floor(y)
  if x < 0 or y < 0 or x >= self.w or y >= self.h then return end
  self.data:setPixel(x, y, 0, 0, 0, 0)
end

function Raster:get(x, y)
  if x < 0 or y < 0 or x >= self.w or y >= self.h then return 0, 0, 0, 0 end
  return self.data:getPixel(x, y)
end

function Raster:opaque(x, y)
  local _, _, _, a = self:get(x, y)
  return a > 0
end

function Raster:rect(x, y, w, h, c)
  for yy = y, y + h - 1 do
    for xx = x, x + w - 1 do self:set(xx, yy, c) end
  end
end

-- Contorno di un rettangolo (spessore 1).
function Raster:frame(x, y, w, h, c)
  self:rect(x, y, w, 1, c)
  self:rect(x, y + h - 1, w, 1, c)
  self:rect(x, y, 1, h, c)
  self:rect(x + w - 1, y, 1, h, c)
end

-- Ellisse piena; clip(x, y) facoltativo limita i pixel disegnati.
function Raster:ellipse(cx, cy, rx, ry, c, clip)
  for y = floor(cy - ry - 1), math.ceil(cy + ry + 1) do
    for x = floor(cx - rx - 1), math.ceil(cx + rx + 1) do
      local dx, dy = (x + 0.5 - cx) / rx, (y + 0.5 - cy) / ry
      if dx * dx + dy * dy <= 1 and (not clip or clip(x, y)) then
        if c == false then self:clear(x, y) else self:set(x, y, c) end
      end
    end
  end
end

function Raster.inEllipse(x, y, cx, cy, rx, ry)
  local dx, dy = (x + 0.5 - cx) / rx, (y + 0.5 - cy) / ry
  return dx * dx + dy * dy <= 1
end

-- Disegna una mappa di caratteri. opts: scale, flip (rotazione 180°), flipX.
function Raster:map(rows, colors, ox, oy, opts)
  opts = opts or {}
  local s = opts.scale or 1
  local h = #rows
  for r = 1, h do
    local row = rows[r]
    local w = #row
    for col = 1, w do
      local c = colors[row:sub(col, col)]
      if c then
        local x, y = col - 1, r - 1
        if opts.flip then x, y = w - col, h - r end
        if opts.flipX then x = w - col end
        for dy = 0, s - 1 do
          for dx = 0, s - 1 do self:set(ox + x * s + dx, oy + y * s + dy, c) end
        end
      end
    end
  end
end

-- Aggiunge un contorno di colore c attorno ai pixel opachi.
function Raster:outline(c, diagonal)
  local marks = {}
  for y = 0, self.h - 1 do
    for x = 0, self.w - 1 do
      if not self:opaque(x, y) then
        local hit = self:opaque(x - 1, y) or self:opaque(x + 1, y) or self:opaque(x, y - 1) or self:opaque(x, y + 1)
        if not hit and diagonal then
          hit = self:opaque(x - 1, y - 1) or self:opaque(x + 1, y - 1) or self:opaque(x - 1, y + 1) or self:opaque(x + 1, y + 1)
        end
        if hit then marks[#marks + 1] = {x, y} end
      end
    end
  end
  for _, m in ipairs(marks) do self:set(m[1], m[2], c) end
end

-- Copia i pixel opachi di un altro Raster.
function Raster:blit(src, ox, oy)
  for y = 0, src.h - 1 do
    for x = 0, src.w - 1 do
      local r, g, b, a = src.data:getPixel(x, y)
      if a > 0 then self:set(ox + x, oy + y, {r, g, b, a}) end
    end
  end
end

-- Applica f(r, g, b, a, x, y) -> r, g, b, a ai pixel opachi di una zona.
function Raster:recolor(x0, y0, x1, y1, f)
  for y = math.max(0, y0), math.min(self.h - 1, y1) do
    for x = math.max(0, x0), math.min(self.w - 1, x1) do
      local r, g, b, a = self.data:getPixel(x, y)
      if a > 0 then self.data:setPixel(x, y, f(r, g, b, a, x, y)) end
    end
  end
end

-- Ingrandimento intero (nearest) in un nuovo Raster.
function Raster:scaled(k)
  local out = Raster.new(self.w * k, self.h * k)
  for y = 0, self.h - 1 do
    for x = 0, self.w - 1 do
      local r, g, b, a = self.data:getPixel(x, y)
      if a > 0 then out:rect(x * k, y * k, k, k, {r, g, b, a}) end
    end
  end
  return out
end

-- Avvolge un ImageData esistente.
function Raster.wrap(data)
  return setmetatable({w = data:getWidth(), h = data:getHeight(), data = data}, Raster)
end

-- Rettangolo pieno con angoli arrotondati di raggio rad (in pixel).
function Raster:roundRect(x, y, w, h, rad, c)
  local x1, y1 = x + w, y + h
  for yy = y, y1 - 1 do
    local cy = math.max(y + rad, math.min(y1 - rad, yy + 0.5))
    for xx = x, x1 - 1 do
      local cx = math.max(x + rad, math.min(x1 - rad, xx + 0.5))
      local dx, dy = xx + 0.5 - cx, yy + 0.5 - cy
      if dx * dx + dy * dy <= rad * rad + 0.01 then self:set(xx, yy, c) end
    end
  end
end

-- Copia ruotata di 180 gradi.
function Raster:rotated180()
  local out = Raster.new(self.w, self.h)
  for y = 0, self.h - 1 do
    for x = 0, self.w - 1 do
      local r, g, b, a = self.data:getPixel(x, y)
      if a > 0 then out.data:setPixel(self.w - 1 - x, self.h - 1 - y, r, g, b, a) end
    end
  end
  return out
end

-- Scale2x (EPX): raddoppia la risoluzione arrotondando le diagonali.
-- Fuori dai bordi si ripete il pixel del bordo.
function Raster:scale2x()
  local w, h, src = self.w, self.h, self.data
  local key, col = {}, {}
  for y = 0, h - 1 do
    for x = 0, w - 1 do
      local r, g, b, a = src:getPixel(x, y)
      local i = y * w + x
      col[i] = {r, g, b, a}
      if a == 0 then key[i] = -1
      else key[i] = ((floor(r * 255 + 0.5) * 256 + floor(g * 255 + 0.5)) * 256 + floor(b * 255 + 0.5)) * 256 + floor(a * 255 + 0.5) end
    end
  end
  local function at(x, y)
    if x < 0 then x = 0 elseif x >= w then x = w - 1 end
    if y < 0 then y = 0 elseif y >= h then y = h - 1 end
    return y * w + x
  end
  local out = Raster.new(w * 2, h * 2)
  local function put(x, y, i)
    local c = col[i]
    if c[4] > 0 then out.data:setPixel(x, y, c[1], c[2], c[3], c[4]) end
  end
  for y = 0, h - 1 do
    for x = 0, w - 1 do
      local p = y * w + x
      local ia, ib, ic, id = at(x, y - 1), at(x + 1, y), at(x - 1, y), at(x, y + 1)
      local A, B, C, D = key[ia], key[ib], key[ic], key[id]
      put(2 * x, 2 * y, (C == A and C ~= D and A ~= B) and ia or p)
      put(2 * x + 1, 2 * y, (A == B and A ~= C and B ~= D) and ib or p)
      put(2 * x, 2 * y + 1, (D == C and D ~= B and C ~= A) and ic or p)
      put(2 * x + 1, 2 * y + 1, (B == D and B ~= A and D ~= C) and id or p)
    end
  end
  return out
end

-- Ricampiona la zona (sx, sy, sw, sh) di un ImageData rgba8 in ow x oh
-- facendo la media delle aree (alpha premoltiplicato). Va bene sia per
-- rimpicciolire sia per ingrandire.
function Raster.resampleData(src, sx, sy, sw, sh, ow, oh)
  local SW = src:getWidth()
  local p = ffi.cast("uint8_t*", src:getFFIPointer())
  local out = love.image.newImageData(ow, oh)
  local fx, fy = sw / ow, sh / oh
  for oy = 0, oh - 1 do
    local y0, y1 = sy + oy * fy, sy + (oy + 1) * fy
    for ox = 0, ow - 1 do
      local x0, x1 = sx + ox * fx, sx + (ox + 1) * fx
      local ar, ag, ab, aa, tw = 0, 0, 0, 0, 0
      for yy = floor(y0), math.ceil(y1) - 1 do
        local wy = math.min(y1, yy + 1) - math.max(y0, yy)
        for xx = floor(x0), math.ceil(x1) - 1 do
          local wgt = (math.min(x1, xx + 1) - math.max(x0, xx)) * wy
          local o = (yy * SW + xx) * 4
          local a = p[o + 3] / 255 * wgt
          ar, ag, ab = ar + p[o] / 255 * a, ag + p[o + 1] / 255 * a, ab + p[o + 2] / 255 * a
          aa, tw = aa + a, tw + wgt
        end
      end
      if aa > 0 then out:setPixel(ox, oy, ar / aa, ag / aa, ab / aa, aa / tw) end
    end
  end
  return out
end

return Raster

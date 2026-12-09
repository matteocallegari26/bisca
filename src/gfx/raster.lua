-- Disegno su ImageData (funziona senza love.graphics, quindi anche nei test).
local Raster = {}
Raster.__index = Raster

local floor = math.floor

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

return Raster

-- Kit di disegno "a inchiostro": forme vettoriali (poligoni, curve, tratti)
-- trasformate in pixel netti, con contorno, quattro toni di luce e retino.
-- Le misure sono in unità; la tela ha `s` pixel per unità, quindi lo stesso
-- disegno si può generare a qualunque definizione. Non usa love.graphics.
local ffi = require("ffi")
local P = require("src.gfx.palette")

local floor, ceil, max, min = math.floor, math.ceil, math.max, math.min

local Ink = {}
Ink.__index = Ink
local Mask = {}
Mask.__index = Mask

---------------------------------------------------------------- colori

-- Toni di un materiale: le ombre virano al viola, le luci al giallo caldo.
function Ink.tones(c)
  if c.base then return c end
  local function mix(a, b, t) return {a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t} end
  local function mul(a, k) return {a[1] * k, a[2] * k, a[3] * k} end
  local cold, warm = {0.20, 0.07, 0.34}, {1, 0.96, 0.80}
  return {
    base = c,
    dark = mix(mul(c, 0.74), cold, 0.16),
    deep = mix(mul(c, 0.50), cold, 0.26),
    lite = mix(c, warm, 0.26),
    hi   = mix(c, warm, 0.58),
    line = mix(mul(c, 0.20), P.ink, 0.62),
  }
end

local function bytes(c)
  return floor(min(1, c[1]) * 255 + 0.5), floor(min(1, c[2]) * 255 + 0.5), floor(min(1, c[3]) * 255 + 0.5)
end

---------------------------------------------------------------- tela

function Ink.new(wu, hu, s)
  local w, h = ceil(wu * s - 1e-6), ceil(hu * s - 1e-6)
  local data = love.image.newImageData(w, h)
  return setmetatable({w = w, h = h, s = s, data = data, p = ffi.cast("uint8_t*", data:getFFIPointer()),
    ox = 0, oy = 0, k = 1, fx = 1}, Ink)
end

-- Da qui in poi le forme si disegnano spostate in (x, y) e scalate di k.
-- flip le ribalta in orizzontale attorno a x (la luce non si ribalta).
function Ink:at(x, y, k, flip)
  self.ox, self.oy, self.k, self.fx = x or 0, y or 0, k or 1, flip and -1 or 1
  return self
end

function Ink:mask()
  return setmetatable({c = self, w = self.w, h = self.h, m = ffi.new("uint8_t[?]", self.w * self.h),
    x0 = self.w, y0 = self.h, x1 = -1, y1 = -1, v = 1}, Mask)
end

---------------------------------------------------------------- maschere

-- Le forme aggiunte dopo cut() tolgono, dopo add() tornano ad aggiungere.
function Mask:cut() self.v = 0; return self end
function Mask:add() self.v = 1; return self end

function Mask:area()
  local n = 0
  for i = 0, self.w * self.h - 1 do n = n + self.m[i] end
  return n
end

function Mask:touch(x0, y0, x1, y1)
  if self.v == 0 then return end
  self.x0, self.y0 = min(self.x0, max(0, x0)), min(self.y0, max(0, y0))
  self.x1, self.y1 = max(self.x1, min(self.w - 1, x1)), max(self.y1, min(self.h - 1, y1))
end

-- Poligono pieno (regola pari-dispari), campionato al centro dei pixel.
function Mask:poly(pts)
  local c = self.c
  local S = c.s * c.k
  local OX, OY, fx = c.ox * c.s, c.oy * c.s, c.fx
  local n = #pts / 2
  local X, Y = {}, {}
  local ymin, ymax, xmin, xmax = 1e9, -1e9, 1e9, -1e9
  for i = 1, n do
    X[i], Y[i] = pts[i * 2 - 1] * S * fx + OX, pts[i * 2] * S + OY
    ymin, ymax = min(ymin, Y[i]), max(ymax, Y[i])
    xmin, xmax = min(xmin, X[i]), max(xmax, X[i])
  end
  local y0, y1 = max(0, ceil(ymin - 0.5)), min(self.h - 1, ceil(ymax - 0.5) - 1)
  local w, m, v = self.w, self.m, self.v
  for y = y0, y1 do
    local yc = y + 0.5
    local xs, k = {}, 0
    local j = n
    for i = 1, n do
      local a, b = Y[i], Y[j]
      if (a > yc) ~= (b > yc) then
        k = k + 1
        xs[k] = X[i] + (yc - a) / (b - a) * (X[j] - X[i])
      end
      j = i
    end
    table.sort(xs)
    for q = 1, k - 1, 2 do
      local xa, xb = max(0, ceil(xs[q] - 0.5)), min(w - 1, ceil(xs[q + 1] - 0.5) - 1)
      for x = xa, xb do m[y * w + x] = v end
    end
  end
  self:touch(ceil(xmin - 0.5), y0, ceil(xmax - 0.5) - 1, y1)
  return self
end

-- Punti di una curva morbida (Catmull-Rom) che passa per i punti dati.
function Ink.smooth(pts, closed, steps)
  steps = steps or 7
  local n = #pts / 2
  local out = {}
  local function at(i)
    if closed then i = (i - 1) % n + 1 else i = max(1, min(n, i)) end
    return pts[i * 2 - 1], pts[i * 2]
  end
  for i = 1, closed and n or n - 1 do
    local ax, ay = at(i - 1); local bx, by = at(i); local cx, cy = at(i + 1); local dx, dy = at(i + 2)
    for q = 0, steps - 1 do
      local t = q / steps
      local t2, t3 = t * t, t * t * t
      out[#out + 1] = 0.5 * (2 * bx + (cx - ax) * t + (2 * ax - 5 * bx + 4 * cx - dx) * t2 + (3 * bx - ax - 3 * cx + dx) * t3)
      out[#out + 1] = 0.5 * (2 * by + (cy - ay) * t + (2 * ay - 5 * by + 4 * cy - dy) * t2 + (3 * by - ay - 3 * cy + dy) * t3)
    end
  end
  if not closed then out[#out + 1], out[#out + 2] = pts[n * 2 - 1], pts[n * 2] end
  return out
end

function Mask:blob(pts) return self:poly(Ink.smooth(pts, true)) end

function Mask:ell(cx, cy, rx, ry, rot)
  ry = ry or rx
  local n = max(12, min(64, ceil(max(rx, ry) * self.c.s * self.c.k * 1.6)))
  local cr, sr = math.cos(rot or 0), math.sin(rot or 0)
  local pts = {}
  for i = 0, n - 1 do
    local a = i / n * 2 * math.pi
    local x, y = math.cos(a) * rx, math.sin(a) * ry
    pts[#pts + 1] = cx + x * cr - y * sr
    pts[#pts + 1] = cy + x * sr + y * cr
  end
  return self:poly(pts)
end

function Mask:rect(x, y, w, h) return self:poly({x, y, x + w, y, x + w, y + h, x, y + h}) end

function Mask:rrect(x, y, w, h, r)
  local pts = {}
  for q = 0, 3 do
    local cx = (q == 0 or q == 3) and x + w - r or x + r
    local cy = (q <= 1) and y + h - r or y + r
    for i = 0, 6 do
      local a = (q + i / 6) * math.pi / 2
      pts[#pts + 1] = cx + math.cos(a) * r
      pts[#pts + 1] = cy + math.sin(a) * r
    end
  end
  return self:poly(pts)
end

-- Tratto a spessore variabile (w0 all'inizio, w1 alla fine, wm al centro).
function Mask:line(pts, w0, w1, wm, straight)
  w1 = w1 or w0
  if not straight then pts = Ink.smooth(pts, false, 8) end
  local n = #pts / 2
  local len, acc = 0, {0}
  for i = 2, n do
    local dx, dy = pts[i * 2 - 1] - pts[i * 2 - 3], pts[i * 2] - pts[i * 2 - 2]
    len = len + math.sqrt(dx * dx + dy * dy); acc[i] = len
  end
  local c = self.c
  local S = c.s * c.k
  local OX, OY, fx = c.ox * c.s, c.oy * c.s, c.fx
  local w, h, m, v = self.w, self.h, self.m, self.v
  local function disc(x, y, r)
    r = max(r, 0.5)
    local X0, X1, Y0, Y1 = max(0, floor(x - r)), min(w - 1, ceil(x + r)), max(0, floor(y - r)), min(h - 1, ceil(y + r))
    for yy = Y0, Y1 do
      for xx = X0, X1 do
        local dx, dy = xx + 0.5 - x, yy + 0.5 - y
        if dx * dx + dy * dy <= r * r then m[yy * w + xx] = v end
      end
    end
    self:touch(X0, Y0, X1, Y1)
  end
  local function width(t)
    if wm then
      if t < 0.5 then return w0 + (wm - w0) * t * 2 end
      return wm + (w1 - wm) * (t - 0.5) * 2
    end
    return w0 + (w1 - w0) * t
  end
  for i = 2, n do
    local ax, ay, bx, by = pts[i * 2 - 3] * S * fx + OX, pts[i * 2 - 2] * S + OY, pts[i * 2 - 1] * S * fx + OX, pts[i * 2] * S + OY
    local d = math.sqrt((bx - ax) ^ 2 + (by - ay) ^ 2)
    local steps = max(1, ceil(d / 0.4))
    for q = 0, steps do
      local t = (acc[i - 1] + (acc[i] - acc[i - 1]) * q / steps) / max(len, 1e-6)
      disc(ax + (bx - ax) * q / steps, ay + (by - ay) * q / steps, width(t) * S / 2)
    end
  end
  return self
end

-- Unione con un'altra maschera.
function Mask:join(o)
  for y = o.y0, o.y1 do
    for x = o.x0, o.x1 do
      if o.m[y * self.w + x] ~= 0 then self.m[y * self.w + x] = self.v end
    end
  end
  self:touch(o.x0, o.y0, o.x1, o.y1)
  return self
end

---------------------------------------------------------------- colorare

local offsets = {}
local function discOffsets(r)
  local key = floor(r * 4 + 0.5)
  if not offsets[key] then
    local l, R = {}, ceil(r)
    for y = -R, R do
      for x = -R, R do
        if (x ~= 0 or y ~= 0) and x * x + y * y <= r * r + 0.3 then l[#l + 1] = {x, y} end
      end
    end
    offsets[key] = l
  end
  return offsets[key]
end

-- Colora una maschera. mat: colore o toni. opts:
--   ol    spessore del contorno esterno in unità (default 0.5, 0 = niente)
--   line  colore del contorno;  clip  maschera che limita il disegno
--   sh    profondità dell'ombra in basso a destra, deep una seconda ombra
--   hl    luce in alto a sinistra;  flat  niente luci
--   tex   function(x, y, tono) -> tono ("deep" "dark" "base" "lite" "hi") o colore
function Ink:fill(mask, mat, opts)
  opts = opts or {}
  local t = Ink.tones(mat)
  local w, h, m, p = self.w, self.h, mask.m, self.p
  local clip = opts.clip and opts.clip.m
  local S = self.s * self.k
  if mask.x1 < mask.x0 then return mask end
  -- contorno
  local ol = (opts.ol or 0.5) * S
  if ol > 0 then
    local r, g, b = bytes(opts.line or t.line)
    local off = discOffsets(max(1, ol))
    for y = mask.y0, mask.y1 do
      for x = mask.x0, mask.x1 do
        local i = y * w + x
        if m[i] ~= 0 then
          local edge = x == 0 or y == 0 or x == w - 1 or y == h - 1 or m[i - 1] == 0 or m[i + 1] == 0 or m[i - w] == 0 or m[i + w] == 0
          if edge then
            for q = 1, #off do
              local xx, yy = x + off[q][1], y + off[q][2]
              if xx >= 0 and yy >= 0 and xx < w and yy < h then
                local j = yy * w + xx
                if m[j] == 0 and (not clip or clip[j] ~= 0) then
                  p[j * 4], p[j * 4 + 1], p[j * 4 + 2], p[j * 4 + 3] = r, g, b, 255
                end
              end
            end
          end
        end
      end
    end
  end
  -- toni
  local B = {}
  for k, c in pairs(t) do B[k] = {bytes(c)} end
  local sh = (opts.flat and 0 or opts.sh or 1.6) * S
  local dp = (opts.flat and 0 or opts.deep or 0) * S
  local hl = (opts.flat and 0 or opts.hl or 0.6) * S
  local tex = opts.tex
  local inv = 1 / S
  local OX, OY = self.ox * self.s, self.oy * self.s
  -- fuori dalla tela la forma continua: niente ombre sui bordi tagliati
  local function hole(x, y)
    x, y = floor(x + 0.5), floor(y + 0.5)
    if x < 0 then x = 0 elseif x >= w then x = w - 1 end
    if y < 0 then y = 0 elseif y >= h then y = h - 1 end
    return m[y * w + x] == 0
  end
  for y = mask.y0, mask.y1 do
    for x = mask.x0, mask.x1 do
      local i = y * w + x
      if m[i] ~= 0 and (not clip or clip[i] ~= 0) then
        local tone = "base"
        if dp > 0 and hole(x + dp, y + dp * 0.8) then tone = "deep"
        elseif sh > 0 and hole(x + sh, y + sh * 0.8) then tone = "dark"
        elseif sh > 0 and (x + y) % 2 == 0 and hole(x + sh * 1.5, y + sh * 1.2) then tone = "dark"
        elseif hl > 0 and hole(x - hl, y - hl) then tone = "lite" end
        local c = B[tone]
        if tex then
          local r = tex((x + 0.5 - OX) * inv * self.fx, (y + 0.5 - OY) * inv, tone, x, y)
          if type(r) == "string" then c = B[r] elseif r then c = {bytes(r)} end
        end
        local o = i * 4
        p[o], p[o + 1], p[o + 2], p[o + 3] = c[1], c[2], c[3], 255
      end
    end
  end
  return mask
end

-- Colore pieno senza luci né contorno. alpha: 0.5 = retino a scacchiera.
function Ink:paint(mask, col, clip, dither)
  local r, g, b = bytes(col)
  local w, p, m, c = self.w, self.p, mask.m, clip and clip.m
  for y = mask.y0, mask.y1 do
    for x = mask.x0, mask.x1 do
      local i = y * w + x
      if m[i] ~= 0 and (not c or c[i] ~= 0) and (not dither or (x + y) % 2 == 0) then
        p[i * 4], p[i * 4 + 1], p[i * 4 + 2], p[i * 4 + 3] = r, g, b, 255
      end
    end
  end
  return mask
end

-- Moltiplica o mescola i pixel già disegnati sotto la maschera: f(r,g,b) 0..255.
function Ink:tint(mask, f, clip)
  local w, p, m, c = self.w, self.p, mask.m, clip and clip.m
  for y = mask.y0, mask.y1 do
    for x = mask.x0, mask.x1 do
      local i = y * w + x
      local o = i * 4
      if m[i] ~= 0 and p[o + 3] > 0 and (not c or c[i] ~= 0) then
        local r, g, b = f(p[o], p[o + 1], p[o + 2], x, y)
        p[o], p[o + 1], p[o + 2] = max(0, min(255, r)), max(0, min(255, g)), max(0, min(255, b))
      end
    end
  end
  return mask
end

-- Tratto d'inchiostro (o di colore) sopra al disegno.
function Ink:stroke(pts, w0, col, opts)
  opts = opts or {}
  return self:paint(self:mask():line(pts, w0, opts.w1, opts.wm, opts.straight), col or P.ink, opts.clip)
end

-- Copia un ImageData rgba8 (pixel opachi) con l'angolo in (x, y), in pixel.
function Ink:blit(src, x, y, shadow)
  local sw, sh = src:getWidth(), src:getHeight()
  local q, p, w, h = ffi.cast("uint8_t*", src:getFFIPointer()), self.p, self.w, self.h
  for yy = 0, sh - 1 do
    for xx = 0, sw - 1 do
      local dx, dy = x + xx, y + yy
      local a = q[(yy * sw + xx) * 4 + 3]
      if a > 0 and dx >= 0 and dy >= 0 and dx < w and dy < h then
        local o, i = (dy * w + dx) * 4, (yy * sw + xx) * 4
        if shadow then
          p[o], p[o + 1], p[o + 2] = p[o] * shadow, p[o + 1] * shadow, p[o + 2] * shadow
        elseif a == 255 or p[o + 3] == 0 then
          p[o], p[o + 1], p[o + 2], p[o + 3] = q[i], q[i + 1], q[i + 2], a
        else
          local t = a / 255
          for c = 0, 2 do p[o + c] = q[i + c] * t + p[o + c] * (1 - t) end
        end
      end
    end
  end
end

return Ink

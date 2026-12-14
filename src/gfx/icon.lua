-- Scrive file .ico (voci DIB a 32 bit) a partire da ImageData quadrate.
local Icon = {}

local function pack(fmt, ...) return love.data.pack("string", fmt, ...) end
local function byte(v) return math.floor(math.max(0, math.min(1, v)) * 255 + 0.5) end

-- Una voce: BITMAPINFOHEADER, pixel BGRA dal basso verso l'alto, maschera AND a zero.
local function dib(img)
  local w, h = img:getDimensions()
  local maskRow = math.ceil(w / 32) * 4
  local parts = {pack("<I4i4i4I2I2I4I4i4i4I4I4", 40, w, h * 2, 1, 32, 0, w * h * 4 + maskRow * h, 0, 0, 0, 0)}
  for y = h - 1, 0, -1 do
    local row = {}
    for x = 0, w - 1 do
      local r, g, b, a = img:getPixel(x, y)
      row[#row + 1] = string.char(byte(b), byte(g), byte(r), byte(a))
    end
    parts[#parts + 1] = table.concat(row)
  end
  parts[#parts + 1] = string.rep("\0", maskRow * h)
  return table.concat(parts)
end

function Icon.encode(imageDatas)
  local n = #imageDatas
  local header = {pack("<I2I2I2", 0, 1, n)}
  local bodies = {}
  local offset = 6 + 16 * n
  for i, img in ipairs(imageDatas) do
    local w, h = img:getDimensions()
    local body = dib(img)
    bodies[i] = body
    header[#header + 1] = pack("<BBBBI2I2I4I4", w >= 256 and 0 or w, h >= 256 and 0 or h, 0, 0, 1, 32, #body, offset)
    offset = offset + #body
  end
  return table.concat(header) .. table.concat(bodies)
end

-- Disegno dell'icona: tappeto verde con cornice dorata e la coppa al centro.
local function clamp01(v) return math.max(0, math.min(1, v)) end
local function mix(a, b, t) return {a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t} end

-- Copia src (alfa normale) sopra dst in (ox, oy); shadow la disegna come ombra scura.
local function over(dst, src, ox, oy, shadow)
  local W, H = dst:getDimensions()
  local w, h = src:getDimensions()
  for y = 0, h - 1 do
    for x = 0, w - 1 do
      local dx, dy = ox + x, oy + y
      if dx >= 0 and dy >= 0 and dx < W and dy < H then
        local r, g, b, a = src:getPixel(x, y)
        if shadow then r, g, b, a = 0, 0, 0, a * 0.45 end
        if a > 0 then
          local R, G, B, A = dst:getPixel(dx, dy)
          local oa = a + A * (1 - a)
          if oa > 0 then
            dst:setPixel(dx, dy, (r * a + R * A * (1 - a)) / oa, (g * a + G * A * (1 - a)) / oa,
              (b * a + B * A * (1 - a)) / oa, oa)
          end
        end
      end
    end
  end
end

function Icon.art(size)
  local P = require("src.gfx.palette")
  local Raster = require("src.gfx.raster")
  local out = love.image.newImageData(size, size)
  local m, rad = size * 0.03, size * 0.2
  local bw = math.max(1.2, size * 0.05)
  local rim = math.max(0.8, size * 0.012)
  local felt = P.themes.normal
  local goldHi = mix(P.gold, {1, 1, 1}, 0.35)
  local c = size / 2
  for y = 0, size - 1 do
    for x = 0, size - 1 do
      local px, py = x + 0.5, y + 0.5
      local qx, qy = math.abs(px - c) - (c - m - rad), math.abs(py - c) - (c - m - rad)
      local ox, oy = math.max(qx, 0), math.max(qy, 0)
      local d = math.sqrt(ox * ox + oy * oy) + math.min(math.max(qx, qy), 0) - rad
      local a = clamp01(0.5 - d)
      if a > 0 then
        local col
        if d > -rim then col = P.ink
        elseif d > -bw then col = mix(goldHi, P.goldDark, py / size)
        elseif d > -bw - rim then col = P.ink
        else
          local t = py / size
          col = mix(felt[3], felt[1], t)
          local v = ((px - c) ^ 2 + (py - c * 0.9) ^ 2) / (c * c)
          col = mix(col, felt[1], clamp01(v * 0.6))
        end
        out:setPixel(x, y, col[1], col[2], col[3], a)
      end
    end
  end
  local art = require("src.gfx.suits").art(3)
  if art then
    local s = size * 0.62
    local w, h = art:getDimensions()
    local k = math.min(s / w, s / h)
    local ow, oh = math.max(1, math.floor(w * k + 0.5)), math.max(1, math.floor(h * k + 0.5))
    local small = Raster.resampleData(art, 0, 0, w, h, ow, oh)
    local ox, oy = math.floor((size - ow) / 2), math.floor((size - oh) / 2 + size * 0.02)
    local sh = math.max(1, math.floor(size * 0.025))
    over(out, small, ox + sh, oy + sh, true)
    over(out, small, ox, oy)
  end
  return out
end


-- Icone delle app per telefono: misure di Android (48-512) e iPhone (il resto).
Icon.SIZES = {20, 29, 40, 48, 58, 60, 72, 76, 80, 87, 96, 120, 144, 152, 167, 180, 192, 512, 1024}
-- Su iPhone le icone non possono avere trasparenza (la forma la dà il sistema).
Icon.IOS = {}
for _, n in ipairs({20, 29, 40, 58, 60, 76, 80, 87, 120, 152, 167, 180, 1024}) do Icon.IOS[n] = true end

-- La stessa icona senza trasparenza: dove era trasparente si vede il colore
-- del bordo (l'inchiostro), mescolato ai bordi sfumati.
function Icon.opaque(data)
  local ink = require("src.gfx.palette").ink
  local w, h = data:getDimensions()
  local out = love.image.newImageData(w, h)
  for y = 0, h - 1 do
    for x = 0, w - 1 do
      local r, g, b, a = data:getPixel(x, y)
      out:setPixel(x, y, r * a + ink[1] * (1 - a), g * a + ink[2] * (1 - a), b * a + ink[3] * (1 - a), 1)
    end
  end
  return out
end

return Icon

-- Cornici dei pannelli: lavagna d'osteria con bordo di legno, e le varianti
-- laccata (boss) e dorata. Un'immagine 64x64 logica divisa in nove parti:
-- gli angoli restano fissi, i lati e il centro si allungano.
local P = require("src.gfx.palette")
local Ink = require("src.gfx.ink")

local Frames = {SIZE = 64, CORNER = 10, THICK = 3.5}

local INK = P.ink
local hex, mix = P.hex, P.mix
local K = 4   -- pixel reali per unità logica

local STYLES = {
  wood = {side = hex("8a5730"), slate = hex("2b2638"), nail = P.gold},
  red  = {side = hex("a32c3c"), slate = hex("45182a"), nail = P.gold},
  gold = {side = hex("d79a35"), slate = hex("2b2638"), nail = P.white},
}

local function hash(x, y)
  local n = math.sin(x * 12.9898 + y * 78.233) * 43758.5453
  return n - math.floor(n)
end

function Frames.data(name)
  local st = STYLES[name]
  local S = Frames.SIZE * K
  local c = Ink.new(S, S, 1)
  local th = Frames.THICK * K
  local R = 4.5 * K
  local outer = c:mask():rrect(3, 3, S - 6, S - 6, R - 3)
  c:paint(c:mask():rrect(0, 0, S, S, R), INK)
  local inner = c:mask():rrect(th, th, S - th * 2, S - th * 2, R * 0.55)
  -- assi del bordo: la venatura corre lungo il lato
  local t = Ink.tones(st.side)
  c:fill(outer, t, {ol = 0, sh = 3, hl = 2.4, tex = function(x, y, tone)
    local dx, dy = math.min(x, S - x), math.min(y, S - y)
    local along, across = x, y
    if dx < dy then along, across = y, x end
    if math.abs(dx - dy) < 0.8 and dx < th then return "deep" end
    local v = math.sin(across * 1.15 + math.sin(along * 0.045 + across * 0.6) * 1.1)
    if tone == "base" then
      if v > 0.80 then return "dark" elseif v < -0.88 then return "lite" end
    end
    return tone
  end})
  -- lavagna: appena più chiara al centro, con polvere di gesso
  c:fill(inner, st.slate, {ol = 2, sh = 0, hl = 0, line = INK, tex = function(x, y)
    local n = hash(math.floor(x / 2), math.floor(y / 2))
    local edge = math.min(x - th, y - th, S - th - x, S - th - y)
    if edge < 5 and (x - th < 5 or y - th < 5) then return mix(st.slate, INK, 0.55) end
    if n > 0.965 then return mix(st.slate, P.white, 0.035) end
    return st.slate
  end})
  for _, p in ipairs({{th * 0.56, th * 0.56}, {S - th * 0.56, th * 0.56}, {th * 0.56, S - th * 0.56}, {S - th * 0.56, S - th * 0.56}}) do
    c:fill(c:mask():ell(p[1] + (p[1] < S / 2 and 2 or -2), p[2] + (p[2] < S / 2 and 2 or -2), 3.4), st.nail, {ol = 1.2, sh = 1.4, hl = 1})
  end
  return c.data
end

local quads

-- Disegna la cornice img nel rettangolo (x, y, w, h) logico.
function Frames.draw(img, x, y, w, h)
  local S, C = Frames.SIZE, Frames.CORNER
  if not quads then
    quads = {}
    local a = {{0, C}, {C, S - 2 * C}, {S - C, C}}
    for i = 1, 3 do
      quads[i] = {}
      for j = 1, 3 do quads[i][j] = love.graphics.newQuad(a[i][1], a[j][1], a[i][2], a[j][2], S, S) end
    end
  end
  local xs, ys = {x, x + C, x + w - C}, {y, y + C, y + h - C}
  local kx, ky = {1, (w - 2 * C) / (S - 2 * C), 1}, {1, (h - 2 * C) / (S - 2 * C), 1}
  for i = 1, 3 do
    for j = 1, 3 do love.graphics.draw(img, quads[i][j], xs[i], ys[j], 0, kx[i], ky[j]) end
  end
end

return Frames

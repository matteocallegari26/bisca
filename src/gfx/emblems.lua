-- Emblemi dei jolly in alta definizione: ogni funzione disegna in 24x24 unità
-- sulla tela già posizionata con at().
local P = require("src.gfx.palette")
local Ink = require("src.gfx.ink")

local INK = P.ink
local mix, hex = P.mix, P.hex

local E = {}

function E.moneybag(c)
  local bag = c:mask():blob({9, 8, 15, 8, 20, 14, 20.4, 19.6, 16, 22, 8, 22, 3.6, 19.6, 4, 14})
  c:fill(bag, P.tan, {ol = 1, sh = 2.6, deep = 1, hl = 1.2})
  c:fill(c:mask():blob({8, 2.4, 10.4, 4, 12, 2, 13.8, 4, 16.4, 2.6, 15, 7.4, 9, 7.4}), P.tan, {ol = 1, sh = 1.2, hl = 0.8})
  c:fill(c:mask():rrect(8, 6.4, 8, 2.6, 1), P.redDark, {ol = 0.8, sh = 0.8, hl = 0.6})
  c:fill(c:mask():ell(12, 15.4, 4.2), P.gold, {ol = 0.8, sh = 1.1, hl = 0.8})
  c:stroke({12, 13, 12, 17.8}, 1.2, P.goldDark, {straight = true})
end

function E.zero(c)
  local m = c:mask():ell(12, 12, 8, 10); m:cut():ell(12, 12, 3.8, 5.8)
  c:fill(m, P.cyan, {ol = 1.1, sh = 1.8, deep = 0.8, hl = 1.1})
  c:stroke({6.4, 7.6, 8.6, 4.8}, 1, P.white)
end

local function miniCard(c, cx, cy, ang, draw)
  local ca, sa = math.cos(ang), math.sin(ang)
  local function R(x, y) return cx + x * ca - y * sa, cy + x * sa + y * ca end
  local pts = {}
  for _, p in ipairs({{-4.6, -6.4}, {4.6, -6.4}, {4.6, 6.4}, {-4.6, 6.4}}) do local x, y = R(p[1], p[2]); pts[#pts + 1] = x; pts[#pts + 1] = y end
  c:fill(c:mask():poly(pts), P.cream, {ol = 1, sh = 1, hl = 0.8})
  draw(R)
end

local function heart(R, s)
  local pts = {}
  for _, p in ipairs({{0, 3.4}, {-3, 0.2}, {-2.6, -2.2}, {-1, -2.6}, {0, -1.2}, {1, -2.6}, {2.6, -2.2}, {3, 0.2}}) do
    local x, y = R(p[1] * s, p[2] * s); pts[#pts + 1] = x; pts[#pts + 1] = y
  end
  return pts
end

function E.twins(c)
  miniCard(c, 8, 11, -0.22, function(R) c:fill(c:mask():blob(heart(R, 1)), P.red, {ol = 0.5, sh = 0.8, hl = 0.6}) end)
  miniCard(c, 16, 13, 0.22, function(R) c:fill(c:mask():blob(heart(R, 1)), P.blue, {ol = 0.5, sh = 0.8, hl = 0.6}) end)
end

-- Berretto da giullare a tre punte con i sonagli, sopra un cuore.
function E.matto(c)
  local function R(x, y) return 12 + x, 17.4 + y end
  c:fill(c:mask():blob(heart(R, 1.75)), P.red, {ol = 0.7, sh = 1.3, deep = 0.6, hl = 0.8})
  c:stroke({8.1, 16.2, 8.6, 14.9, 9.8, 14.4}, 0.7, P.white)
  local left = {5.8, 13.2, 5.2, 9.4, 3.8, 7.8, 1.9, 8.6, 2.2, 5.2, 5.2, 3.6, 8.6, 5.2, 11.6, 9.4, 11.6, 13.2}
  local right = {}
  for i = 1, #left, 2 do right[i], right[i + 1] = 24 - left[i], left[i + 1] end
  c:fill(c:mask():blob(left), P.purple, {ol = 0.7, sh = 1.2, deep = 0.5, hl = 0.8})
  c:fill(c:mask():blob(right), P.green, {ol = 0.7, sh = 1.2, deep = 0.5, hl = 0.8})
  c:fill(c:mask():blob({8.2, 13.2, 9, 7.6, 12, 2.6, 15, 7.6, 15.8, 13.2}), P.gold, {ol = 0.7, sh = 1.2, deep = 0.5, hl = 0.8})
  c:fill(c:mask():rrect(5, 11.8, 14, 2.6, 1.2), P.redDark, {ol = 0.7, sh = 0.6, hl = 0.5})
  for _, b in ipairs({{2.1, 9.4}, {12, 2.3}, {21.9, 9.4}}) do
    c:fill(c:mask():ell(b[1], b[2], 1.35), P.gold, {ol = 0.6, sh = 0.6, hl = 0.5})
    c:stroke({b[1] - 0.7, b[2] + 0.3, b[1] + 0.7, b[2] + 0.3}, 0.35, P.ink, {straight = true})
  end
end

function E.clock(c)
  for _, s in ipairs({-1, 1}) do
    c:fill(c:mask():ell(12 + s * 5.4, 4.6, 3.2, 2.6, s * 0.6), P.gold, {ol = 0.9, sh = 1, hl = 0.8})
    c:fill(c:mask():line({12 + s * 5, 19.6, 12 + s * 7.4, 22.4}, 2.2), P.goldDark, {ol = 0.8, sh = 0.6, hl = 0.4})
  end
  c:fill(c:mask():ell(12, 13, 9), P.red, {ol = 1, sh = 2, hl = 1.2})
  c:fill(c:mask():ell(12, 13, 6.6), P.cream, {ol = 0.8, sh = 0, hl = 0})
  for i = 0, 11 do
    local a = i * math.pi / 6
    c:paint(c:mask():ell(12 + math.cos(a) * 5.4, 13 + math.sin(a) * 5.4, i % 3 == 0 and 0.75 or 0.4), INK)
  end
  c:stroke({12, 13, 12, 8.8}, 1.2, INK, {straight = true}); c:stroke({12, 13, 15.4, 14.6}, 1.2, P.redDark, {straight = true})
  c:paint(c:mask():ell(12, 13, 1), INK)
  c:fill(c:mask():ell(12, 2.8, 1.3), P.goldDark, {ol = 0.7, sh = 0.5, hl = 0.3})
end

function E.crystal(c)
  c:fill(c:mask():blob({5, 19, 8, 17, 16, 17, 19, 19, 20, 22.4, 4, 22.4}), P.gold, {ol = 1, sh = 1.2, hl = 0.9})
  local m = c:mask():ell(12, 10.4, 8.4)
  c:fill(m, hex("8a5fe0"), {ol = 1, sh = 2.8, deep = 1.2, hl = 1.3, tex = function(x, y, t)
    local v = math.sin(x * 0.7 + math.sin(y * 0.8) * 1.6)
    if t == "base" and v > 0.55 then return hex("74d8ee") elseif t == "base" and v < -0.6 then return hex("e08ad0") end
    return t
  end})
  c:stroke({6.6, 9, 8, 5.8, 10.6, 4.4}, 1.3, P.white, {w1 = 0.8}); c:paint(c:mask():ell(6.8, 11.4, 0.7), P.white)
  local s = {}
  for i = 0, 7 do local a, r = i * math.pi / 4, i % 2 == 0 and 2.8 or 0.8; s[#s + 1] = 13.4 + math.cos(a) * r; s[#s + 1] = 11.6 + math.sin(a) * r end
  c:paint(c:mask():poly(s), P.white)
end

function E.flask(c)
  c:fill(c:mask():blob({10, 2, 14, 2, 14.2, 8, 16, 10, 8, 10, 9.8, 8}), hex("3f9a5c"), {ol = 1, sh = 1.2, hl = 0.8})
  c:fill(c:mask():rrect(9.6, 0.8, 4.8, 3, 0.8), P.tan, {ol = 0.8, sh = 0.8, hl = 0.6})
  local m = c:mask():blob({12, 8.6, 17.6, 11, 20, 16, 17.4, 21.4, 12, 22.6, 6.6, 21.4, 4, 16, 6.4, 11})
  c:fill(m, hex("3f9a5c"), {ol = 1, sh = 2.2, hl = 1.2})
  -- paglia intrecciata
  c:fill(c:mask():blob({4, 15.4, 12, 14.2, 20, 15.4, 19, 20, 16, 22.6, 8, 22.6, 5, 20}), P.tan, {ol = 0.8, sh = 1.8, hl = 1, tex = function(x, y, t)
    local a, b = math.floor(x / 1.7), math.floor(y / 1.7)
    if (a + b) % 2 == 0 then return t == "base" and "dark" or t end
    return t
  end})
  c:stroke({7.4, 12.4, 8.6, 10.8}, 1, P.white)
end

function E.card(c)
  miniCard(c, 9.4, 12.6, -0.24, function(R)
    c:fill(c:mask():blob(heart(R, 0.9)), P.blue, {ol = 0.4, sh = 0.6, hl = 0.4})
  end)
  miniCard(c, 14, 11.4, 0.14, function(R)
    c:fill(c:mask():blob(heart(R, 1.1)), P.red, {ol = 0.5, sh = 0.8, hl = 0.6})
    local x, y = R(-3, -4.6); c:paint(c:mask():ell(x, y, 0.8), P.red)
    x, y = R(3, 4.6); c:paint(c:mask():ell(x, y, 0.8), P.red)
  end)
end

function E.glass(c)
  c:fill(c:mask():blob({7, 20.4, 12, 19.4, 17, 20.4, 17, 22.6, 7, 22.6}), hex("cfeaf2"), {ol = 1, sh = 0.9, hl = 0.6})
  c:fill(c:mask():rect(11.2, 14, 1.6, 6.4), hex("cfeaf2"), {ol = 0.9, sh = 0.4, hl = 0.3})
  local m = c:mask():blob({6, 1.6, 18, 1.6, 19, 8, 16, 13.4, 12, 15, 8, 13.4, 5, 8})
  c:fill(m, hex("dff3f8"), {ol = 1, sh = 1.4, hl = 0.8})
  c:fill(c:mask():blob({5.6, 7, 12, 6.2, 18.4, 7, 15.6, 12.6, 12, 14, 8.4, 12.6}), hex("a8263c"), {ol = 0, sh = 1.4, hl = 0, clip = m})
  c:paint(c:mask():ell(12, 7, 6, 1.1), hex("d0485a"), m)
  c:stroke({7.6, 4, 7.4, 8, 8.8, 11}, 0.9, P.white)
end

function E.coins(c)
  local function pile(x, n, y0)
    for i = 0, n - 1 do
      local y = y0 - i * 3
      c:fill(c:mask():blob({x - 5.4, y, x, y + 1.6, x + 5.4, y, x + 5.4, y + 2.8, x, y + 4.6, x - 5.4, y + 2.8}), P.goldDark, {ol = 0.9, sh = 1, hl = 0.6})
      c:fill(c:mask():ell(x, y, 5.4, 1.9), P.gold, {ol = 0.6, sh = 0.7, hl = 0.7})
    end
  end
  pile(16.4, 3, 18); pile(7.6, 5, 18.4)
end

function E.flame(c)
  c:fill(c:mask():blob({12, 0.6, 14.4, 6, 18, 9.4, 20, 15, 17, 21, 12, 22.8, 7, 21, 4, 15, 5.6, 10, 8, 11.6, 9, 6.4}), P.orange, {ol = 1, sh = 2.2, hl = 1.2, line = hex("5c1a1a")})
  c:fill(c:mask():blob({12.4, 8, 14, 12, 16.6, 15, 15.4, 20, 12, 21.6, 8.6, 20, 7.6, 15.6, 10, 15, 10.6, 11.6}), P.gold, {ol = 0, sh = 1.2, hl = 0.8})
  c:paint(c:mask():blob({12, 14.6, 13.8, 17.6, 12, 21, 10.2, 17.6}), P.white)
end

function E.book(c)
  c:fill(c:mask():poly({4, 3.6, 19, 2.6, 20.4, 20.6, 5.4, 22}), P.redDark, {ol = 1, sh = 1.6, hl = 1})
  c:fill(c:mask():poly({6.4, 19, 19.6, 17.8, 19.8, 20.2, 7, 21.4}), P.cream, {ol = 0.6, sh = 0.6, hl = 0})
  c:fill(c:mask():poly({4, 3.6, 18.4, 2.6, 19.2, 17.6, 5, 18.8}), P.red, {ol = 0.8, sh = 1.4, hl = 1})
  c:fill(c:mask():poly({8, 6.6, 16, 6, 16.4, 12, 8.4, 12.6}), P.cream, {ol = 0.7, sh = 0.8, hl = 0.5})
  c:fill(c:mask():ell(12.2, 9.4, 1.9), P.gold, {ol = 0.5, sh = 0.6, hl = 0.5})
  c:stroke({6.2, 4, 7, 18}, 0.9, P.gold, {straight = true})
end

function E.arrows(c)
  c:fill(c:mask():poly({7, 1.6, 12.2, 8.6, 9.4, 8.6, 9.4, 20.6, 4.6, 20.6, 4.6, 8.6, 1.8, 8.6}), P.green, {ol = 1, sh = 1.3, hl = 1})
  c:fill(c:mask():poly({17, 22.4, 11.8, 15.4, 14.6, 15.4, 14.6, 3.4, 19.4, 3.4, 19.4, 15.4, 22.2, 15.4}), P.red, {ol = 1, sh = 1.3, hl = 1})
end

function E.palette(c)
  local m = c:mask():blob({11, 3, 19, 5, 22.4, 11, 20, 17, 15.6, 16.4, 14, 19.6, 9, 21, 3.4, 17.4, 2, 11, 5, 5})
  m:cut():ell(15.2, 12.6, 1.7, 1.5)
  c:fill(m, P.tan, {ol = 1, sh = 1.8, hl = 1.1})
  for _, p in ipairs({{7, 8, P.red}, {12, 6.4, P.gold}, {17, 8.4, P.blue}, {5.6, 13, P.green}, {9, 17, P.purple}}) do
    c:fill(c:mask():ell(p[1], p[2], 1.8, 1.6), p[3], {ol = 0.5, sh = 0.7, hl = 0.6})
  end
  c:fill(c:mask():line({22, 1.6, 13, 12.6}, 1.6, 1.4, nil, true), P.brown, {ol = 0.8, sh = 0.4, hl = 0.3})
  c:fill(c:mask():blob({13.8, 10.6, 14.8, 12, 11, 15.6, 11.4, 12.4}), P.red, {ol = 0.8, sh = 0.6, hl = 0.3})
end

function E.trophy(c)
  for _, s in ipairs({-1, 1}) do
    local m = c:mask():line({12 + s * 5, 4.4, 12 + s * 10, 4.4, 12 + s * 9, 10, 12 + s * 4.4, 11.6}, 1.9)
    c:fill(m, P.goldDark, {ol = 0.9, sh = 0.6, hl = 0.6})
  end
  c:fill(c:mask():blob({5.4, 1.8, 18.6, 1.8, 18, 9, 15, 13.4, 12, 14.6, 9, 13.4, 6, 9}), P.gold, {ol = 1, sh = 2.2, deep = 0.8, hl = 1.2})
  c:fill(c:mask():rect(10.8, 14, 2.4, 4), P.goldDark, {ol = 0.8, sh = 0.6, hl = 0.4})
  c:fill(c:mask():blob({6.6, 18, 12, 17.2, 17.4, 18, 18.2, 22.4, 5.8, 22.4}), P.redDark, {ol = 1, sh = 1.2, hl = 0.8})
  local s = {}
  for i = 0, 9 do local a, r = -math.pi / 2 + i * math.pi / 5, i % 2 == 0 and 3.2 or 1.4; s[#s + 1] = 12 + math.cos(a) * r; s[#s + 1] = 7.6 + math.sin(a) * r end
  c:paint(c:mask():poly(s), P.white)
end

function E.buoy(c)
  local m = c:mask():ell(12, 12, 10.2); m:cut():ell(12, 12, 4.4)
  c:fill(m, P.red, {ol = 1, sh = 2, hl = 1.2, tex = function(x, y, t)
    local a = (math.atan2(y - 12, x - 12) + math.pi / 8) % (math.pi / 2)
    if a < math.pi / 4 then
      if t == "dark" or t == "deep" then return hex("c9bfd0") end
      return P.white
    end
    return t
  end})
  c:stroke({5.8, 7.4, 8, 5.2}, 1.1, P.white)
end

function E.mirror(c)
  c:fill(c:mask():line({12, 15, 12, 22}, 3, 3.6, nil, true), P.goldDark, {ol = 1, sh = 0.9, hl = 0.7})
  c:fill(c:mask():ell(12, 9, 8.2, 8.2), P.gold, {ol = 1, sh = 1.8, hl = 1.2})
  local g = c:mask():ell(12, 9, 5.8, 5.8)
  c:fill(g, hex("a8def0"), {ol = 0.7, sh = 1.6, hl = 0})
  c:stroke({8, 11, 12.4, 5}, 1.5, P.white, {clip = g, straight = true}); c:stroke({11, 13, 15.6, 6.6}, 0.8, P.white, {clip = g, straight = true})
  for _, p in ipairs({{12, 0.9}, {4, 9}, {20, 9}}) do c:fill(c:mask():ell(p[1], p[2], 1.3), P.red, {ol = 0.7, sh = 0.5, hl = 0.4}) end
end

function E.compact(c)
  c:fill(c:mask():ell(12, 8, 8.6, 7), P.pink, {ol = 1, sh = 1.7, hl = 1})
  local g = c:mask():ell(12, 8, 6.2, 4.8)
  c:fill(g, hex("bfe9f6"), {ol = 0.7, sh = 1.2, hl = 0})
  c:stroke({8.6, 10, 12.2, 5}, 1.3, P.white, {clip = g, straight = true})
  c:fill(c:mask():blob({3.4, 17, 12, 14.8, 20.6, 17, 19.6, 21, 12, 23, 4.4, 21}), P.pink, {ol = 1, sh = 1.5, hl = 1})
  c:fill(c:mask():ell(12, 17.8, 5.8, 2), hex("f6d2c0"), {ol = 0.6, sh = 0.8, hl = 0})
  c:fill(c:mask():rrect(9.6, 13.8, 4.8, 2, 0.6), P.gold, {ol = 0.7, sh = 0.5, hl = 0.4})
end

function E.plusminus(c)
  c:fill(c:mask():poly({9.6, 1.4, 14.4, 1.4, 14.4, 5.4, 18.4, 5.4, 18.4, 10.2, 14.4, 10.2, 14.4, 14.2, 9.6, 14.2, 9.6, 10.2, 5.6, 10.2, 5.6, 5.4, 9.6, 5.4}), P.green, {ol = 1, sh = 1.3, hl = 1})
  c:fill(c:mask():poly({5.6, 17, 18.4, 17, 18.4, 21.8, 5.6, 21.8}), P.red, {ol = 1, sh = 1.3, hl = 1})
end

return E

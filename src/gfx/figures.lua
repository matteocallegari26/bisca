-- Figure intere delle carte (fante, cavallo, re): 100x180 pixel ciascuna,
-- disegnate a inchiostro. Ogni seme ha i suoi colori e i suoi personaggi.
local P = require("src.gfx.palette")
local Ink = require("src.gfx.ink")
local Portrait = require("src.gfx.portrait")
local Suits = require("src.gfx.suits")

local Figures = {W = 100, H = 180}

local INK = P.ink
local hex, mix = P.hex, P.mix

-- main e second: stoffe; trim: bordi; horse: {manto, criniera}
local LOOK = {
  { -- bastoni: gente di bosco
    main = hex("3f9a4c"), second = hex("8a5a32"), trim = P.gold, hose = {hex("e9dcc0"), hex("3f9a4c")}, horse = {hex("8f5a34"), hex("3d2418")},
    fante = {jaw = "round", hair = hex("a8622c"), hairStyle = "short", hat = {type = "alpine", c = hex("2f7a3c"), c2 = P.red, feather = P.white}, mouth = "smile", freckles = true, cheeks = true, nose = "button"},
    cavallo = {jaw = "square", hair = P.hairBrown, hairStyle = "short", hat = {type = "musketeer", c = hex("5d3a22"), c2 = hex("3f9a4c"), feather = hex("8fd88a")}, mustache = P.hairBrown, mustacheStyle = "curl", mouth = "flat"},
    re = {jaw = "wide", hair = P.hairBrown, hairStyle = "long", beard = P.hairBrown, mustache = P.hairBrown, beardStyle = "forked", hat = {type = "crown", c2 = hex("3f9a4c"), c3 = P.red}, mouth = "flat", nose = "big", thickBrows = true},
  },
  { -- spade: gente d'arme
    main = hex("3a78c4"), second = hex("5a6480"), trim = hex("cfd8e6"), hose = {hex("2c4f8c"), hex("cfd8e6")}, horse = {hex("d9d6dd"), hex("8d8798")},
    fante = {jaw = "long", hair = P.hairBlack, hairStyle = "bob", hat = {type = "beret", c = hex("2f5fa6"), feather = P.white}, mouth = "smirk", brows = "sly", nose = "long", skin = hex("f2cda8")},
    cavallo = {jaw = "square", hair = P.hairBlack, hairStyle = "short", hat = {type = "musketeer", c = hex("27406e"), c2 = P.gold, feather = P.white}, mustache = P.hairBlack, mustacheStyle = "thin", brows = "angry", nose = "hook", mouth = "flat", skin = P.skinTan},
    re = {jaw = "long", hair = hex("cfcad8"), hairStyle = "long", beard = hex("cfcad8"), mustache = hex("cfcad8"), beardStyle = "long", hat = {type = "crown", c2 = hex("3a78c4"), c3 = P.red}, mouth = "flat", brows = "angry", nose = "long", thickBrows = true, age = true},
  },
  { -- coppe: gente di cantina
    main = hex("d0433f"), second = hex("7a2348"), trim = P.gold, hose = {hex("f0dfc0"), hex("d0433f")}, horse = {hex("4a3340"), hex("1f1620")},
    fante = {jaw = "round", hair = P.hairBlonde, hairStyle = "bowl", hat = {type = "beret", c = hex("b8323a"), feather = hex("ffd98a")}, mouth = "laugh", cheeks = true, nose = "button"},
    cavallo = {jaw = "thin", hair = P.hairRed, hairStyle = "long", hat = {type = "musketeer", c = hex("7a2348"), c2 = P.gold, feather = hex("ff9a8a")}, mouth = "lips", lashes = true, nose = "button", iris = P.green},
    re = {jaw = "wide", hair = P.white, hairStyle = "short", beard = P.white, mustache = P.white, hat = {type = "crown", c2 = hex("d0433f"), c3 = P.gold}, mouth = "laugh", redNose = true, nose = "big", cheeks = true},
  },
  { -- denari: gente di mercato
    main = hex("e0a02c"), second = hex("6a3fa0"), trim = P.white, hose = {hex("6a3fa0"), hex("e8c46a")}, horse = {hex("c99a5a"), hex("f1e2bd")},
    fante = {jaw = "thin", hair = P.hairBlack, hairStyle = "curly", hat = {type = "beret", c = hex("6a3fa0"), feather = P.gold}, mouth = "grin", goldTooth = true, skin = P.skinTan},
    cavallo = {jaw = "round", hair = P.hairBlack, hairStyle = "side", hat = {type = "musketeer", c = hex("4b2c78"), c2 = P.gold, feather = P.gold}, beard = P.hairBlack, beardStyle = "goatee", mustache = P.hairBlack, mustacheStyle = "thin", mouth = "smirk", skin = P.skinTan},
    re = {jaw = "square", hair = P.hairBlack, hairStyle = "bob", beard = P.hairBlack, mustache = P.hairBlack, mustacheStyle = "curl", hat = {type = "crown", c2 = hex("6a3fa0"), c3 = P.green}, mouth = "flat", skin = P.skinTan, nose = "hook", earrings = true},
  },
}
Figures.LOOK = LOOK

local OL = 1.5

local function head(c, ox, oy, o, cx, ey, k)
  local f = c.fx
  c:at(ox + f * (cx - 24 * k), oy + ey - 22 * k, k, f < 0)
  Portrait.hairBack(c, o, Portrait.JAWS[o.jaw or "round"].w)
  Portrait.head(c, o)
  c:at(ox, oy, 1, c.fx < 0)
end

-- Mano chiusa con le dita, centrata in (x, y).
local function hand(c, x, y, skin, r)
  r = r or 5
  local m = c:mask():blob({x - r, y - r * 0.5, x - r * 0.3, y - r * 0.95, x + r * 0.8, y - r * 0.7, x + r, y + r * 0.3, x + r * 0.4, y + r * 0.95, x - r * 0.7, y + r * 0.7})
  local t = Portrait.skinTones(skin or P.skin)
  c:fill(m, t, {ol = 1.3, sh = 1.6, hl = 1})
  for i = -1, 1 do c:stroke({x - r * 0.5, y + i * r * 0.45, x + r * 0.5, y + i * r * 0.45 - 0.5}, 0.8, t.deep, {clip = m, straight = true}) end
end

-- Il seme impugnato in (x, y): bastoni e spade quasi in verticale (tilt in
-- radianti), la coppa per lo stelo, il denaro dal bordo.
local function held(c, ox, oy, s, x, y, tilt)
  tilt = tilt * c.fx
  local img, cx, cy
  if s <= 2 then
    local k = 0.68
    -- le immagini puntano a 45 gradi: il bastone a sinistra, la spada a destra
    local turn = (s == 1 and math.pi / 4 or -math.pi / 4) + tilt
    img = Suits.rotated(s, k, turn)
    local reach = (s == 1 and 27 or 34)
    cx, cy = x + c.fx * math.sin(tilt) * reach, y - math.cos(tilt) * reach
  elseif s == 3 then
    img = Suits.rotated(s, 0.52, tilt * 0.5)
    cx, cy = x, y - 11
  else
    img = Suits.rotated(s, 0.64, tilt)
    cx, cy = x, y - 22
  end
  c:blit(img, math.floor(ox + c.fx * cx - img:getWidth() / 2 + 0.5), math.floor(oy + cy - img:getHeight() / 2 + 0.5))
end

local function diamonds(c2, step)
  return function(x, y, tone)
    local a = (x + y * 0.8) % step
    local b = (x - y * 0.8) % step
    if a < 1.2 or b < 1.2 then return tone == "dark" and mix(c2, INK, 0.3) or c2 end
    return tone
  end
end

local function bands(c2, step)
  return function(x, _, tone)
    if math.floor(x / step) % 2 == 0 then return tone == "dark" and mix(c2, INK, 0.28) or c2 end
    return tone
  end
end

---------------------------------------------------------------- fante

local function fante(c, ox, oy, s)
  local L = LOOK[s]
  local o = L.fante
  local skin = o.skin or P.skin
  c:at(ox, oy, 1, c.fx < 0)
  -- mantello corto
  c:fill(c:mask():blob({34, 74, 27, 96, 22, 132, 34, 141, 50, 136, 68, 142, 82, 130, 76, 96, 68, 74}), mix(L.second, INK, 0.12), {ol = OL, sh = 4, hl = 1.5, tex = function(x, y, t)
    if math.sin(x * 0.55 + y * 0.03) > 0.8 and t == "base" then return "dark" end
    return t
  end})
  -- gambe in due colori, scarpe a punta
  for i, d in ipairs({-1, 1}) do
    local X = function(v) return 52 + d * v end
    c:fill(c:mask():poly({X(1.5), 112, X(13), 112, X(12.4), 134, X(11), 148, X(11.4), 166, X(3.4), 166, X(2.6), 148, X(2.2), 134}), L.hose[i], {ol = OL, sh = 2.6, hl = 1.4})
    c:stroke({X(4), 137, X(8), 138.6, X(11.4), 137}, 1, Ink.tones(L.hose[i]).dark)
    c:fill(c:mask():blob({X(2.4), 162.6, X(12), 162, X(14.6), 167, X(24), 170.4, X(26.4), 168.4, X(24.8), 174.4, X(12), 175.4, X(2.6), 174.6}), hex("6b3f26"), {ol = OL, sh = 2, hl = 1.2})
  end
  -- gonnellino a pieghe
  c:fill(c:mask():blob({37, 96, 52, 94, 67, 96, 76, 118, 69, 124.4, 60.4, 119.6, 52, 124.4, 43.6, 119.6, 35, 124.4, 28, 118}), L.main, {ol = OL, sh = 3, hl = 1.4, tex = bands(mix(L.main, P.white, 0.82), 5.2)})
  -- busto con abbottonatura
  local body = c:mask():blob({38, 72, 46, 69, 58, 69, 66, 72, 69, 84, 66, 101, 52, 103, 38, 101, 35, 84})
  c:fill(body, L.main, {ol = OL, sh = 4, hl = 1.8})
  c:fill(c:mask():poly({46, 68, 58, 68, 56, 103, 48, 103}), L.second, {ol = 1, sh = 2, hl = 1.2, clip = body})
  for i = 0, 3 do c:paint(c:mask():ell(52, 80 + i * 5.6, 1.5), L.trim) end
  -- cintura
  c:fill(c:mask():blob({36.6, 98.4, 52, 100.4, 67.4, 98.4, 67.4, 103.6, 52, 105.8, 36.6, 103.6}), hex("5a3820"), {ol = 1.2, sh = 1.4, hl = 1})
  c:fill(c:mask():rrect(47.6, 99, 8.8, 7.6, 1.4), P.gold, {ol = 1.2, sh = 1.4, hl = 1}); c:paint(c:mask():rect(50.4, 101.6, 3.2, 2.6), INK)
  -- borsa
  c:fill(c:mask():blob({61, 104, 70, 103.6, 73, 111, 68, 116.4, 61.6, 114.4}), L.second, {ol = 1.3, sh = 2, hl = 1.2})
  -- braccio sul fianco
  c:fill(c:mask():line({72, 88, 81.6, 95.6, 70.6, 103}, 8.4, 6.4), L.main, {ol = OL, sh = 2.4, hl = 1.4})
  c:fill(c:mask():blob({62, 74, 70, 72.4, 78.4, 79, 78.6, 89.4, 71, 93, 64.4, 88}), L.main, {ol = OL, sh = 3, hl = 1.6, tex = bands(mix(L.main, P.white, 0.82), 4)})
  hand(c, 68.6, 102.6, skin, 4)
  -- braccio alzato con il seme
  c:fill(c:mask():line({32, 88, 20.6, 94, 17.6, 84}, 8.4, 6.6), L.main, {ol = OL, sh = 2.4, hl = 1.4})
  c:fill(c:mask():blob({42, 74, 34, 72.4, 25.6, 79, 25.4, 89.4, 33, 93, 39.6, 88}), L.main, {ol = OL, sh = 3, hl = 1.6, tex = bands(mix(L.main, P.white, 0.82), 4)})
  held(c, ox, oy, s, 17, 81, s == 1 and -0.10 or (s == 2 and -0.06 or 0))
  hand(c, 17, 81.4, skin, 4.8)
  -- collo e gorgiera
  c:fill(c:mask():rect(47, 62, 10, 10), Portrait.skinTones(skin), {ol = 0, sh = 0, hl = 0})
  head(c, ox, oy, o, 52, 48, 1.36)
  local ruff = c:mask()
  for i = 0, 6 do ruff:ell(38.6 + i * 4.5, 70.6 + math.sin(i / 6 * math.pi) * 3, 3.6, 3.4) end
  c:fill(ruff, P.white, {ol = 1.3, sh = 1.8, hl = 0.8})
end

---------------------------------------------------------------- cavallo

local function cavallo(c, ox, oy, s)
  local L = LOOK[s]
  local o = L.cavallo
  local skin = o.skin or P.skin
  local coat, mane = L.horse[1], L.horse[2]
  local far = mix(coat, INK, 0.34)
  c:at(ox, oy, 1, c.fx < 0)
  -- coda
  c:fill(c:mask():blob({84, 112, 92, 114, 98, 126, 97, 146, 99, 158, 90, 152, 87, 138, 82, 126}), mane, {ol = OL, sh = 3, hl = 1.6, tex = Portrait.tex.strands(0.5, 0.2)})
  -- zampe lontane
  c:fill(c:mask():line({76, 138, 82, 152, 78, 164, 79, 171}, 9, 5.6, 6.4), far, {ol = OL, sh = 2, hl = 0})
  c:fill(c:mask():line({36, 138, 24, 146, 21, 156}, 9, 5.4, 7), far, {ol = OL, sh = 2, hl = 0})
  c:fill(c:mask():blob({17, 154, 24, 154, 25, 160, 17, 161}), hex("3a2c34"), {ol = 1.2, sh = 1.4, hl = 0.8})
  c:fill(c:mask():blob({74.6, 169, 83, 169, 84.6, 175, 73.6, 175}), hex("3a2c34"), {ol = 1.2, sh = 1.4, hl = 0.8})
  -- corpo, collo e testa in un pezzo solo
  local m = c:mask():blob({30, 112, 46, 108, 70, 107, 84, 110, 90, 122, 87, 137, 76, 143, 56, 144, 40, 143, 30, 136, 26, 124})
  m:blob({26, 130, 21, 114, 23.6, 100, 19, 92, 25, 79, 34, 78.6, 43, 92, 47, 108, 44, 128})
  m:blob({31, 78, 35, 86, 29, 93, 20, 98, 12.6, 107.6, 5.6, 109, 2.4, 104.4, 5, 97.6, 13.6, 88, 20, 79.6, 26, 76})
  c:fill(m, coat, {ol = OL, sh = 5, deep = 1.6, hl = 2})
  -- orecchie, occhio, narice
  c:fill(c:mask():poly({25.4, 79, 24, 68.6, 31.4, 76.6}), coat, {ol = 1.3, sh = 1.6, hl = 1})
  c:fill(c:mask():poly({30, 78.4, 32.4, 67.6, 36, 79}), coat, {ol = 1.3, sh = 1.6, hl = 1})
  c:paint(c:mask():ell(19.6, 88, 2.5, 2.2), INK); c:paint(c:mask():ell(18.8, 87.2, 0.9), P.white)
  c:stroke({15.8, 85, 19, 83.6, 22.6, 84.6}, 1.2, Ink.tones(coat).deep)
  c:paint(c:mask():ell(6.4, 102.6, 1.3, 1), INK)
  c:stroke({4.4, 106.6, 8.6, 106, 11, 103.6}, 1.1, Ink.tones(coat).deep)
  -- criniera
  c:fill(c:mask():blob({28, 73.6, 35.6, 73, 43, 82, 48, 96, 50, 111, 44.4, 112.6, 42.4, 101, 37.6, 91, 31, 82.6, 23.6, 83.6}), mane, {ol = OL, sh = 2.6, hl = 1.4, tex = Portrait.tex.strands(0.45, 0.9)})
  -- zampe vicine
  c:fill(c:mask():line({68, 136, 72, 150, 65, 160, 66, 171}, 11.4, 6, 7), coat, {ol = OL, sh = 2.6, hl = 1.4})
  c:fill(c:mask():line({40, 136, 41, 152, 39, 162, 40, 171}, 10.6, 6, 6.6), coat, {ol = OL, sh = 2.6, hl = 1.4})
  for _, x in ipairs({66, 40}) do c:fill(c:mask():blob({x - 4.6, 168.6, x + 4.2, 168.6, x + 5.8, 175.4, x - 6, 175.4}), hex("3a2c34"), {ol = 1.3, sh = 1.6, hl = 1}) end
  -- gualdrappa
  local cloth = c:mask():blob({36, 111, 52, 106.6, 74, 107, 80, 112, 82, 132, 79, 147, 66, 143.6, 52, 148, 38.6, 143.6, 35, 128})
  c:fill(cloth, L.main, {ol = OL, sh = 4, hl = 1.8, tex = diamonds(mix(L.main, INK, 0.22), 9)})
  c:stroke({37.4, 139.4, 52, 143.6, 66, 139.4, 79, 142.6}, 2.6, L.trim, {clip = cloth})
  c:stroke({37.4, 141.4, 52, 145.6, 66, 141.4, 79, 144.6}, 0.9, INK, {clip = cloth})
  -- briglie
  c:stroke({12.4, 91, 15.4, 96.4, 13, 103.4}, 1.8, L.trim); c:stroke({21, 80.4, 25, 87, 24.4, 94}, 1.8, L.trim)
  c:stroke({14.6, 97.6, 30, 104, 50, 98}, 1.5, hex("5a3820"))
  -- gamba e stivale
  c:fill(c:mask():line({58, 108, 51, 122, 53, 136}, 12, 8, 10), L.hose[1], {ol = OL, sh = 3, hl = 1.5})
  c:fill(c:mask():blob({47.6, 127, 58.4, 126, 58.6, 142, 56.6, 148.6, 43, 150, 42, 146, 48, 142}), hex("5a3820"), {ol = OL, sh = 2.4, hl = 1.4})
  c:fill(c:mask():blob({46, 125.6, 60, 124.6, 60.4, 129.4, 46, 130.4}), hex("8a5a32"), {ol = 1.2, sh = 1.4, hl = 1})
  -- mantello al vento
  c:fill(c:mask():blob({62, 70, 74, 74, 86, 88, 98, 94, 96, 106, 84, 110, 70, 106, 62, 92}), L.second, {ol = OL, sh = 3.4, hl = 1.6, tex = function(x, y, t)
    if math.sin((x - y) * 0.5) > 0.82 and t == "base" then return "dark" end
    return t
  end})
  -- busto
  local body = c:mask():blob({46, 72, 54, 69.4, 64, 69.4, 71, 73, 72, 86, 70, 106, 58, 110, 48, 106, 45, 88})
  c:fill(body, L.main, {ol = OL, sh = 3.8, hl = 1.8})
  c:fill(c:mask():poly({52, 68, 62, 68, 60, 110, 53, 110}), mix(L.main, P.white, 0.75), {ol = 1, sh = 1.8, hl = 0, clip = body})
  for i = 0, 3 do c:paint(c:mask():ell(56.6, 79 + i * 6, 1.4), L.second) end
  c:fill(c:mask():blob({46.4, 99, 58, 101.4, 70.8, 99, 70.4, 104, 58, 106.6, 47, 104}), hex("5a3820"), {ol = 1.2, sh = 1.4, hl = 1})
  -- braccio con le redini
  c:fill(c:mask():line({49, 80, 41, 92, 50, 98}, 9.6, 6.4), L.main, {ol = OL, sh = 2.6, hl = 1.4})
  hand(c, 50.6, 98, skin, 4.2)
  -- braccio alzato con il seme
  c:fill(c:mask():line({68, 80, 80, 89, 84.6, 80}, 9.6, 6.6), L.main, {ol = OL, sh = 2.6, hl = 1.4})
  held(c, ox, oy, s, 85, 76, s <= 2 and 0.10 or 0)
  hand(c, 85, 76.4, skin, 4.6)
  c:fill(c:mask():rect(53, 60, 9, 11), Portrait.skinTones(skin), {ol = 0, sh = 0, hl = 0})
  head(c, ox, oy, o, 57, 47, 1.22)
  c:fill(c:mask():blob({45.6, 70, 57, 73.4, 69, 70, 71.4, 75.4, 57.6, 80, 43.6, 75.4}), P.white, {ol = 1.3, sh = 1.8, hl = 0.8})
end

---------------------------------------------------------------- re

local function ermine(x, y, tone)
  local row = math.floor(y / 6)
  local fx, fy = (x + (row % 2) * 4) % 8, y % 6
  if fx < 1.6 and fy > 1.4 and fy < 4.2 then return INK end
  return tone
end

local function re(c, ox, oy, s)
  local L = LOOK[s]
  local o = L.re
  local skin = o.skin or P.skin
  c:at(ox, oy, 1, c.fx < 0)
  -- schienale del trono
  local back = c:mask():blob({16, 172, 14, 96, 18, 62, 30, 44, 50, 38, 70, 44, 82, 62, 86, 96, 84, 172})
  c:fill(back, hex("7a4a26"), {ol = OL, sh = 4, hl = 2})
  c:fill(c:mask():blob({23, 172, 21, 98, 25, 66, 35, 51, 50, 46, 65, 51, 75, 66, 79, 98, 77, 172}), L.second, {ol = 1.3, sh = 3, hl = 0, tex = diamonds(mix(L.second, P.gold, 0.35), 10)})
  for _, p in ipairs({{17, 60}, {83, 60}}) do c:fill(c:mask():ell(p[1], p[2], 5), P.gold, {ol = OL, sh = 2, hl = 1.4}) end
  -- veste lunga
  local robe = c:mask():blob({36, 76, 50, 72, 64, 76, 75, 104, 81, 140, 86, 174, 50, 178, 14, 174, 19, 140, 25, 104})
  c:fill(robe, L.main, {ol = OL, sh = 5, deep = 1.6, hl = 2, tex = function(x, y, t)
    if math.sin((x - 50) * (0.62 - (y - 76) * 0.0022)) > 0.86 and t == "base" then return "dark" end
    return t
  end})
  -- pannello centrale
  local panel = c:mask():poly({43, 74, 57, 74, 63, 178, 37, 178})
  c:fill(panel, mix(L.second, P.white, 0.12), {ol = 1.2, sh = 2.6, hl = 1.4, clip = robe, tex = diamonds(mix(L.second, P.gold, 0.5), 8)})
  c:stroke({42.6, 74, 36.8, 178}, 2.4, P.gold, {clip = robe, straight = true}); c:stroke({57.4, 74, 63.2, 178}, 2.4, P.gold, {clip = robe, straight = true})
  -- orlo di ermellino
  c:fill(c:mask():blob({13, 166, 30, 170, 50, 171, 70, 170, 87, 166, 89, 174, 70, 179, 50, 180, 30, 179, 11, 174}), P.white, {ol = OL, sh = 2.2, hl = 0.8, tex = ermine})
  -- cintura
  c:fill(c:mask():blob({30, 112, 50, 115.6, 70, 112, 71, 118, 50, 122, 29, 118}), P.goldDark, {ol = 1.3, sh = 1.6, hl = 1.2})
  c:fill(c:mask():ell(50, 118.4, 5, 4.4), P.gold, {ol = 1.3, sh = 1.6, hl = 1.2}); c:fill(c:mask():ell(50, 118.4, 2.4, 2.2), o.hat.c3 or P.red, {ol = 0.9, sh = 0.8, hl = 0.7})
  -- scettro nella mano destra
  c:fill(c:mask():line({84, 78, 79, 150}, 3.2, 2.6, nil, true), P.gold, {ol = 1.3, sh = 1, hl = 0.8})
  c:fill(c:mask():ell(84.4, 73, 5.4), P.gold, {ol = OL, sh = 2, hl = 1.4}); c:fill(c:mask():ell(84.4, 73, 2.6), o.hat.c2 or P.red, {ol = 0.9, sh = 1, hl = 0.8})
  c:fill(c:mask():ell(84.8, 65.6, 2), P.white, {ol = 1.2, sh = 0.9, hl = 0})
  -- maniche
  c:fill(c:mask():blob({66, 80, 75, 86, 85, 102, 84, 110, 76, 122, 69, 114, 66, 100}), L.main, {ol = OL, sh = 3.4, hl = 1.6})
  c:fill(c:mask():line({85.4, 102, 77.6, 120}, 5.6, 5.6, nil, true), P.white, {ol = 1.3, sh = 1.6, hl = 0, tex = ermine})
  hand(c, 81.8, 106, skin, 5)
  c:fill(c:mask():blob({34, 80, 25, 86, 15, 100, 15, 108, 25, 120, 31, 114, 34, 100}), L.main, {ol = OL, sh = 3, hl = 1.6})
  c:fill(c:mask():line({13.6, 99, 24, 118}, 5.6, 5.6, nil, true), P.white, {ol = 1.3, sh = 1.6, hl = 0, tex = ermine})
  held(c, ox, oy, s, 16, 102, s == 1 and -0.07 or 0)
  hand(c, 16.4, 102.6, skin, 5)
  -- mantellina
  c:fill(c:mask():blob({26, 84, 35, 72, 50, 74, 65, 72, 74, 84, 77, 97, 64, 98, 50, 105, 36, 98, 23, 97}), P.white, {ol = OL, sh = 3, hl = 1, tex = ermine})
  head(c, ox, oy, o, 50, 50, 1.36)
end

local DRAW = {[8] = cavallo, [9] = fante, [10] = re}

-- Disegna la figura di rank (8 cavallo, 9 fante, 10 re) con l'angolo in (ox, oy).
-- Fante e re sono ribaltati: il seme sta a destra, lontano dall'indice.
function Figures.draw(c, rank, suit, ox, oy)
  local flip = rank ~= 8
  c:at(0, 0, 1, flip)
  DRAW[rank](c, flip and ox + Figures.W or ox, oy, suit)
  c:at()
end

return Figures

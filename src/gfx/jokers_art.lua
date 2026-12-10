-- Jolly e avversari in alta definizione. Un jolly è 120x168 pixel reali
-- (30x42 logici), il ritratto di un bot 96x96 (24x24 logici).
local P = require("src.gfx.palette")
local Ink = require("src.gfx.ink")
local Portrait = require("src.gfx.portrait")
local Emblems = require("src.gfx.emblems")
local Suits = require("src.gfx.suits")
local CardsArt = require("src.gfx.cards_art")

local Art = {}

local W, H = 120, 168
Art.W, Art.H, Art.BOT = W, H, 96

local INK = P.ink
local hex, mix = P.hex, P.mix
local floor = math.floor

---------------------------------------------------------------- sfondi

-- Ogni sfondo è function(a, b) -> function(x, y) -> colore, in pixel.
local BG = {}

local function dith(x, y) return (floor(x) + floor(y)) % 2 == 0 end

function BG.rays(a, b)
  return function(x, y)
    local ang = math.atan2(y - 78, x - 60)
    if floor((ang + math.pi) / (math.pi / 10)) % 2 == 0 then return a end
    return b
  end
end

function BG.check(a, b)
  return function(x, y) return (floor(x / 13) + floor(y / 13)) % 2 == 0 and a or b end
end

function BG.diag(a, b)
  return function(x, y) return floor((x + y) / 11) % 2 == 0 and a or b end
end

function BG.trunks(a, b)
  return function(x, y)
    local u = (x + math.sin(y * 0.06) * 2) % 26
    if u < 11 then
      if u > 8 then return mix(b, INK, 0.25) end
      return (math.sin(y * 0.35 + floor(x / 26) * 2) > 0.9 and u > 2 and u < 8) and mix(b, INK, 0.25) or b
    end
    return a
  end
end

function BG.dots(a, b)
  return function(x, y)
    local row = floor(y / 14)
    local u, v = (x + (row % 2) * 8) % 16 - 8, y % 14 - 7
    return u * u + v * v < 14 and b or a
  end
end

function BG.waves(a, b)
  return function(x, y)
    local v = (y + math.sin(x * 0.18) * 4) % 18
    if v < 3 then return mix(b, P.white, 0.35) end
    return v < 10 and b or a
  end
end

function BG.night(a, b)
  return function(x, y)
    local d = (x - 92) ^ 2 + (y - 32) ^ 2
    if d < 170 and (x - 98) ^ 2 + (y - 28) ^ 2 > 130 then return hex("ffe9a8") end
    local i, j = floor(x / 15), floor(y / 15)
    local h = math.sin(i * 12.9898 + j * 78.233) * 43758.5453
    h = h - floor(h)
    local cx, cy = i * 15 + 3 + h * 9, j * 15 + 3 + (h * 7 % 1) * 9
    local dx, dy = math.abs(x - cx), math.abs(y - cy)
    if h > 0.45 and (dx < 1 and dy < 2.6 or dy < 1 and dx < 2.6) then return P.white end
    if y > 90 and dith(x, y) then return b end
    return a
  end
end

function BG.bricks(a, b)
  return function(x, y)
    local row = floor(y / 11)
    if y % 11 < 1.6 or (x + (row % 2) * 11) % 22 < 1.6 then return b end
    return a
  end
end

function BG.split(a, b)
  return function(x, y)
    local d = (x - 60) + (y - 84) * 0.35
    if math.abs(d) < 1.6 then return P.white end
    return d < 0 and a or b
  end
end

function BG.paint(a, b)
  local cols = {P.red, P.gold, P.blue, P.green, P.purple, P.pink}
  return function(x, y)
    for i = 1, 11 do
      local h = math.sin(i * 91.7) * 43758.5453; h = h - floor(h)
      local g = math.sin(i * 47.3) * 24634.6345; g = g - floor(g)
      local px, py, r = 10 + h * 100, 10 + g * 120, 5 + (h * 13 % 1) * 8
      local ang = math.atan2(y - py, x - px)
      if math.sqrt((x - px) ^ 2 + (y - py) ^ 2) < r * (1 + 0.22 * math.sin(ang * 5 + i)) then return cols[i % #cols + 1] end
      if math.abs(x - px) < 1.5 and y > py and y < py + r * 2.2 then return cols[i % #cols + 1] end
    end
    return (floor(x / 2) + floor(y / 2)) % 2 == 0 and a or b
  end
end

function BG.grid(a, b)
  return function(x, y)
    local u, v = (x + y) % 18, (x - y) % 18
    if u < 1.6 or v < 1.6 then return b end
    return a
  end
end

---------------------------------------------------------------- personaggi

local TAN = P.skinTan

local LOOK = {
  tesoriere = {emblem = 4, bg = {"grid", "28543f", "3f7a58"}, face = {jaw = "wide", hair = P.hairGray, hairStyle = "bald", glasses = "round", glassesColor = P.goldDark,
    mustache = P.hairGray, shirt = P.cream, collar = true, vest = P.greenDark, bowtie = P.redDark, mouth = "smile", nose = "round", cheeks = true, age = true}},
  coppiere = {emblem = 3, bg = {"rays", "8f2f45", "a94256"}, face = {jaw = "round", hair = P.hairBrown, hairStyle = "curly", shirt = P.red, dots = hex("ffd9a0"),
    collar = true, cheeks = true, mouth = "laugh", nose = "button", freckles = true}},
  spadaccino = {emblem = 2, bg = {"diag", "2b4a78", "355b90"}, face = {jaw = "thin", hair = P.hairBlack, hairStyle = "long", skin = TAN,
    hat = {type = "musketeer", c = P.blueDark, c2 = P.gold, feather = P.white}, mustache = P.hairBlack, mustacheStyle = "curl", beard = P.hairBlack, beardStyle = "goatee",
    shirt = P.blue, collar = true, mouth = "smirk", brows = "angry", nose = "long"}},
  boscaiolo = {emblem = 1, bg = {"trunks", "4f7f4a", "6e4a30"}, face = {jaw = "square", hair = P.hairBrown, hat = {type = "earflap", c = P.red}, hairStyle = "short",
    beard = P.hairBrown, mustache = P.hairBrown, mustacheStyle = "big", shirt = P.red, plaid = true, mouth = "smile", nose = "big", thickBrows = true, cheeks = true}},
  avido = {emblem = "moneybag", bg = {"dots", "4a2c66", "c08a2c"}, face = {jaw = "wide", hair = P.hairBlack, hairStyle = "bald", eyes = "small", brows = "angry", thickBrows = true,
    mouth = "grin", goldTooth = true, nose = "hook", shirt = P.purple, jacket = hex("4b2c78"), chain = true, stubble = true}},
  zero = {emblem = "zero", bg = {"dots", "1f6f78", "49b3bc"}, face = {jaw = "round", hair = P.hairBlonde, hairStyle = "bowl", eyes = "wide", mouth = "o", brows = "raised",
    shirt = P.teal, stripes = P.white, nose = "button", freckles = true}},
  gemello = {emblem = "twins", bg = {"split", "a83a44", "2f64a8"}, face = {jaw = "round", hair = P.orange, hairStyle = "spiky", mouth = "grin", shirt = P.red, half = P.blue,
    cheeks = true, freckles = true, nose = "button", brows = "sly"}},
  ritardatario = {emblem = "clock", bg = {"night", "1d2450", "2b3470"}, face = {jaw = "long", hair = P.hairBrown, hairStyle = "short", hat = {type = "nightcap", c = P.blue, c2 = P.white},
    eyes = "sleepy", mouth = "o", shirt = P.blue, stripes = hex("bcd8f4"), nose = "long", stubble = true, brows = "sad"}},
  indovino = {emblem = "crystal", bg = {"night", "331a55", "4a2a78"}, face = {jaw = "long", hat = {type = "hood", c = hex("6f3fb8"), c2 = P.gold}, beard = P.white, beardStyle = "long",
    mustache = P.white, mustacheStyle = "big", eyes = "wide", iris = P.cyan, shirt = P.purple, nose = "hook", age = true, browColor = P.hairGray, thickBrows = true, brows = "raised"}},
  oste = {emblem = "flask", bg = {"check", "c9564e", "eadfc6"}, face = {jaw = "wide", hair = P.hairBlack, hairStyle = "short", hat = {type = "bandana", c = P.red, c2 = P.white},
    mustache = P.hairBlack, mustacheStyle = "big", cheeks = true, mouth = "smile", shirt = hex("7fb0d8"), apron = true, skin = TAN, nose = "big", thickBrows = true}},
  baro = {emblem = "card", bg = {"diag", "3a2036", "5c2a42"}, face = {jaw = "thin", hair = P.hairBlack, hairStyle = "short", hat = {type = "fedora", c = hex("2e2638"), c2 = P.red},
    glasses = "mask", mustache = P.hairBlack, mustacheStyle = "thin", mouth = "grin", goldTooth = true, shirt = P.white, jacket = hex("3b3350"), collar = true, tie = P.red, nose = "long", brows = "sly"}},
  sommelier = {emblem = "glass", bg = {"bricks", "6b3a3a", "4c2730"}, face = {jaw = "long", hair = P.hairBrown, hairStyle = "short", hat = {type = "beret", c = P.redDark},
    mustache = P.hairBrown, mustacheStyle = "curl", eyes = "squint", mouth = "smile", shirt = P.white, jacket = hex("2f2838"), collar = true, bowtie = P.red, nose = "long", redNose = true, cheeks = true}},
  banchiere = {emblem = "coins", bg = {"grid", "2d5c3c", "58955c"}, face = {jaw = "square", hair = P.hairGray, hairStyle = "side", hat = {type = "tophat", c = hex("332b42"), c2 = P.gold},
    glasses = "mono", mustache = P.hairGray, mustacheStyle = "big", shirt = P.white, jacket = P.greenDark, collar = true, tie = P.gold, nose = "round", brows = "raised", cheeks = true}},
  serie = {emblem = "flame", bg = {"rays", "b84a1e", "d9702a"}, face = {jaw = "square", hair = P.hairBlack, hairStyle = "spiky", hat = {type = "headband", c = P.red}, mouth = "grin",
    eyes = "wide", brows = "angry", shirt = P.orange, stripes = P.gold, skin = TAN, nose = "round"}},
  collezionista = {emblem = "book", bg = {"bricks", "7a5a3c", "553a28"}, face = {jaw = "thin", hair = P.hairGray, hairStyle = "side", glasses = "square", mouth = "smile", shirt = P.cream,
    jacket = P.brown, collar = true, bowtie = P.green, age = true, nose = "long", browColor = P.hairGray}},
  ribaltone = {emblem = "arrows", bg = {"split", "2f8a4e", "b83a3c"}, face = {jaw = "thin", hair = P.purple, hairStyle = "spiky", eyes = "wide", brows = "raised", mouth = "laugh",
    shirt = P.gold, dots = P.purple, nose = "hook", iris = P.green}},
  ritrattista = {emblem = "palette", bg = {"paint", "eee4cc", "e2d6b8"}, face = {jaw = "long", hair = P.hairBrown, hairStyle = "long", hat = {type = "beret", c = hex("332b42")},
    mustache = P.hairBrown, mustacheStyle = "curl", beard = P.hairBrown, beardStyle = "goatee", mouth = "flat", shirt = hex("9fc2dc"), scarf = P.red, nose = "long", brows = "raised"}},
  cappotto = {emblem = "trophy", bg = {"rays", "8a6a1e", "b8902c"}, face = {jaw = "square", hair = P.hairBlack, hairStyle = "short", hat = {type = "fedora", c = hex("8d7f9c"), c2 = P.hairBlack},
    mouth = "smirk", shirt = P.brownDark, highcollar = hex("a8743c"), nose = "long", brows = "sly", stubble = true}},
  salvagente = {emblem = "buoy", bg = {"waves", "2a6f9c", "3f90bc"}, face = {jaw = "wide", hair = P.white, hairStyle = "short", hat = {type = "sailor"}, beard = P.white, mustache = P.white,
    mustacheStyle = "big", mouth = "smile", shirt = P.navy, stripes = P.white, nose = "big", cheeks = true, skin = hex("e6ac80"), age = true}},
  specchio = {emblem = "mirror", mirrored = true, bg = {"split", "5a6fa0", "3fa3b8"}, face = {jaw = "thin", hair = hex("a99ac0"), hairStyle = "bun", mouth = "lips", earrings = true,
    pearls = true, shirt = P.cyan, lashes = true, shadow = P.blue, nose = "button", mole = true}},
  specchietto = {emblem = "compact", bg = {"dots", "c25a8c", "e88ab4"}, face = {jaw = "round", hair = P.pink, hairStyle = "updo", glasses = "cat", glassesColor = P.gold, mouth = "lips",
    earrings = P.white, pearls = true, shirt = P.purple, dots = P.pinkLight, nose = "button", cheeks = true}},
  ripensamento = {emblem = "plusminus", bg = {"waves", "3a5f8c", "5580ac"}, face = {jaw = "long", hair = P.hairBrown, hairStyle = "side", eyes = "wide", brows = "sad", mouth = "frown",
    shirt = P.cyan, jacket = hex("4a5570"), collar = true, tie = P.orange, nose = "round", look = 0.9}},
}
Art.LOOK = LOOK

---------------------------------------------------------------- carta jolly

-- Colori della cornice per rarità: base, medaglione.
local function rarityColors(r)
  local c = P.rarity[r] or P.rarity.comune
  return c, mix(c, INK, 0.45)
end

function Art.joker(def)
  local look = LOOK[def.id] or {emblem = "plusminus", bg = {"grid", "444444", "555555"}, face = {hair = P.hairBrown}}
  local rc, rd = rarityColors(def.rarity)
  local c = CardsArt.body(W, H, rc, {radius = 10, grain = false})
  local win = c:mask():rrect(8, 8, W - 16, H - 16, 5)
  local a, b = hex(look.bg[2]), hex(look.bg[3])
  local pat = BG[look.bg[1]](a, b)
  c:fill(win, a, {ol = 1.6, sh = 0, hl = 0, line = INK, tex = function(x, y)
    local col = pat(x, y)
    -- bordi in ombra, con retino
    local dx, dy = math.abs(x - 60) / 52, math.abs(y - 78) / 84
    local v = math.max(dx, dy * 0.95)
    if v > 0.90 or (v > 0.78 and dith(x, y)) then return mix(col, INK, 0.28) end
    return col
  end})
  -- alone chiaro dietro la testa
  c:tint(c:mask():ell(60, 74, 45, 50), function(r, g, bl, x, y)
    if (x + y) % 2 == 0 then return r + 26, g + 24, bl + 22 end
    return r + 8, g + 8, bl + 7
  end, win)
  local bust = Ink.new(W, H, 1)
  bust:at(60 - 24 * 2.14, 30, 2.14)
  Portrait.draw(bust, look.face)
  if look.mirrored then
    -- lo Specchio: la metà destra è il riflesso, in azzurro
    bust:at()
    bust:tint(bust:mask():rect(60, 0, 60, H), function(r, g, bl) return r * 0.62 + 34, g * 0.66 + 70, bl * 0.66 + 84 end)
  end
  local p, q = c.p, bust.p
  -- ombra del busto sul fondo, poi il busto, tutto dentro la finestra
  for pass = 1, 2 do
    for y = 0, H - 1 do
      for x = 0, W - 1 do
        local i = (y * W + x) * 4
        if win.m[y * W + x] ~= 0 then
          if pass == 1 then
            local sx, sy = x - 4, y - 3
            if sx >= 0 and sy >= 0 and q[(sy * W + sx) * 4 + 3] > 0 then p[i], p[i + 1], p[i + 2] = p[i] * 0.62, p[i + 1] * 0.60, p[i + 2] * 0.66 end
          elseif q[i + 3] > 0 then
            p[i], p[i + 1], p[i + 2] = q[i], q[i + 1], q[i + 2]
          end
        end
      end
    end
  end
  -- nastro in basso con il medaglione dell'emblema
  c:fill(c:mask():poly({8, 138, W - 8, 138, W - 8, H - 8, 8, H - 8}), rd, {ol = 1.6, sh = 2, hl = 1.6, clip = win})
  for _, s in ipairs({-1, 1}) do
    for i = 0, 1 do
      local x = 60 + s * (35 + i * 10)
      c:fill(c:mask():poly({x, 144, x + 3.6, 149.4, x, 154.8, x - 3.6, 149.4}), rc, {ol = 1, sh = 1, hl = 1})
    end
  end
  c:fill(c:mask():ell(60, 138, 26), rc, {ol = 2.4, sh = 3, hl = 2})
  c:fill(c:mask():ell(60, 138, 21.6), mix(INK, rc, 0.16), {ol = 1.4, sh = 0, hl = 0, tex = function(x, y)
    local d = math.sqrt((x - 60) ^ 2 + (y - 138) ^ 2)
    if d < 13 or (d < 17 and dith(x, y)) then return mix(INK, rc, 0.34) end
  end})
  if type(look.emblem) == "number" then
    local img = Suits.image(look.emblem, 34)
    c:blit(img, 60 - 17, 138 - 17)
  else
    c:at(60 - 12 * 1.42, 138 - 12 * 1.42, 1.42)
    Emblems[look.emblem](c)
    c:at()
  end
  if def.rarity == "raro" then
    -- stelle agli angoli
    for _, e in ipairs({{11, 11}, {W - 11, 11}}) do
      local s = {}
      for i = 0, 7 do local ang, r = i * math.pi / 4, i % 2 == 0 and 8 or 2.6; s[#s + 1] = e[1] + math.cos(ang) * r; s[#s + 1] = e[2] + math.sin(ang) * r end
      c:fill(c:mask():poly(s), P.white, {ol = 1.4, sh = 0, hl = 0})
    end
  end
  return c.data
end

---------------------------------------------------------------- bot

local BOTS = {
  -- Zio Gino
  {bg = {"bricks", "5a3c34", "452c2a"}, jaw = "long", hair = P.hairGray, hairStyle = "short", hat = {type = "cap", c = P.brown}, mustache = P.hairGray, mustacheStyle = "big",
   nose = "big", age = true, cheeks = true, mouth = "smile", shirt = P.cream, vest = P.brownDark, collar = true},
  -- Nonna Pina
  {bg = {"check", "5d7f5a", "6f946a"}, jaw = "wide", hair = P.hairGray, hairStyle = "bald", hat = {type = "scarf", c = P.red, c2 = P.white}, glasses = "round", cheeks = true, age = true,
   nose = "button", mouth = "smile", shirt = P.purple, dots = P.pinkLight},
  -- Il Geometra
  {bg = {"grid", "2f5a80", "4a7aa4"}, jaw = "square", hair = P.hairBlack, hairStyle = "side", glasses = "square", nose = "long", mouth = "flat", shirt = P.white, collar = true, tie = P.blue,
   jacket = hex("4a5570")},
  -- Don Peppe
  {bg = {"diag", "4c2233", "5e2b3e"}, jaw = "square", hair = P.hairBlack, hairStyle = "short", hat = {type = "fedora", c = hex("332b42"), c2 = P.hairGray}, mustache = P.hairBlack, mustacheStyle = "thin",
   brows = "angry", thickBrows = true, stubble = true, nose = "hook", mouth = "smirk", shirt = P.white, collar = true, tie = P.redDark, jacket = hex("3b3350"), pin = true, skin = TAN},
  -- La Contessa
  {bg = {"dots", "5c3a78", "7a529a"}, jaw = "thin", hair = P.hairRed, hairStyle = "updo", hat = {type = "tiara", c2 = P.pink}, mouth = "lips", nose = "button", lashes = true, shadow = P.purple,
   mole = true, earrings = true, pearls = true, shirt = P.pink, iris = P.green, skin = hex("f7d3b4"), brows = "raised"},
  -- Bepi
  {bg = {"trunks", "5c8a58", "6e4a30"}, jaw = "wide", hair = P.hairBrown, hairStyle = "short", hat = {type = "alpine", c = P.greenDark, c2 = P.red, feather = P.white}, beard = P.hairBrown,
   mustache = P.hairBrown, redNose = true, nose = "big", cheeks = true, mouth = "laugh", shirt = P.red, plaid = true},
  -- Tonino
  {bg = {"rays", "b86a2c", "cc8238"}, jaw = "square", hair = P.hairBlack, hairStyle = "curly", glasses = "sun", mouth = "grin", goldTooth = true, chain = true, shirt = P.teal, nose = "round", skin = TAN},
  -- Il berretto rosso (solo in multigiocatore, dove i posti sono otto)
  {bg = {"diag", "2f6b6a", "3d8280"}, jaw = "thin", hair = P.hairBlonde, hairStyle = "curly", hat = {type = "beret", c = P.redDark}, mouth = "lips", nose = "button", lashes = true, cheeks = true,
   earrings = true, shirt = P.white, stripes = P.redDark, iris = P.blue},
}
Art.BOTS = BOTS

-- Ritratto incorniciato di un avversario.
function Art.bot(i)
  local o = BOTS[i]
  local S = Art.BOT
  local c = Ink.new(S, S, 1)
  local pat = BG[o.bg[1]](hex(o.bg[2]), hex(o.bg[3]))
  c:fill(c:mask():rect(0, 0, S, S), P.panel, {ol = 0, sh = 0, hl = 0, tex = function(x, y)
    local col = pat(x + 12, y + 20)
    local v = math.max(math.abs(x - 48), math.abs(y - 48)) / 48
    if v > 0.9 or (v > 0.78 and dith(x, y)) then return mix(col, INK, 0.30) end
    return col
  end})
  c:at(48 - 24 * 1.86, 11, 1.86)
  Portrait.draw(c, o)
  return c.data
end

return Art

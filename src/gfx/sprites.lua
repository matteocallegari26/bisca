-- Sprite generati via codice (disegno originale): carte, dorso, jolly, bot,
-- cuori, moneta, semi, logo e icona. Sprites.buildData() lavora solo su
-- ImageData (testabile senza finestra); Sprites.build() crea le Image.

local Palette = require("src.gfx.palette")
local Raster = require("src.gfx.raster")
local Font = require("src.gfx.font")
local Cards = require("src.core.cards")
local Jokers = require("src.core.jokers")

local P = Palette
local INK = P.ink
local floor = math.floor

local Sprites = {CARD_W = 34, CARD_H = 52, JOKER_W = 30, JOKER_H = 42, BOT_SIZE = 24}

function Sprites.fromMap(rows, colors)
  local w = 0
  for _, r in ipairs(rows) do w = math.max(w, #r) end
  local r = Raster.new(w, #rows)
  r:map(rows, colors, 0, 0)
  return r.data
end

---------------------------------------------------------------- semi

local function suitColors(s)
  local sc = P.suit[s]
  if s == 1 then
    return {W = P.brownDark, w = P.brown, g = P.green, d = P.brownDark, m = P.brown, l = sc.light}
  end
  return {d = sc.dark, m = sc.main, l = sc.light}
end

-- 1 Bastoni, 2 Spade, 3 Coppe, 4 Denari
local PIP = {
  [1] = {".WWW.", "WwwwW", "gWwW.", ".WwWg", ".WwW.", "gWwW.", ".WwW.", ".WwW.", "..W.."},
  [2] = {"..d..", ".dld.", ".dld.", ".dld.", ".dld.", "ddddd", "..m..", "..m..", ".ddd."},
  [3] = {"ddddddd", "dlmmmmd", "dmmmmmd", ".dmmmd.", "..ddd..", "...d...", "..ddd..", ".ddddd."},
  [4] = {"..ddd..", ".dmmmd.", "dmlmmmd", "dmmdmmd", "dmmmmmd", ".dmmmd.", "..ddd.."},
}

local PIP_SMALL = {
  [1] = {".WWW.", "WwwwW", ".WwW.", ".WwW.", "..W.."},
  [2] = {"..d..", "..m..", "..m..", "ddddd", "..d.."},
  [3] = {"ddddd", "dmmmd", ".ddd.", "..d..", ".ddd."},
  [4] = {".ddd.", "dmmmd", "dmlmd", "dmmmd", ".ddd."},
}

local function drawPip(r, suit, cx, cy, scale)
  scale = scale or 1
  local rows = PIP[suit]
  local w, h = #rows[1] * scale, #rows * scale
  r:map(rows, suitColors(suit), cx - floor(w / 2), cy - floor(h / 2), {scale = scale})
end

---------------------------------------------------------------- ritratti

local function shirtLayer(spec, shirt)
  local l = Raster.new(24, 24)
  l:ellipse(12, 27, 11.5, 8.5, P.shade(shirt, 0.7))
  l:ellipse(11.3, 27, 10.5, 8.2, shirt)
  if spec.plaid then
    l:recolor(0, 0, 23, 23, function(cr, cg, cb, ca, x, y)
      if x % 4 == 0 or y % 4 == 1 then return cr * 0.65, cg * 0.65, cb * 0.65, ca end
      return cr, cg, cb, ca
    end)
  end
  if spec.stripes then
    l:recolor(0, 0, 23, 23, function(cr, cg, cb, ca, x)
      if x % 3 == 0 then return math.min(1, cr + 0.25), math.min(1, cg + 0.25), math.min(1, cb + 0.25), ca end
      return cr, cg, cb, ca
    end)
  end
  if spec.half then
    local h = spec.half
    l:recolor(12, 0, 23, 23, function(cr, cg, cb, ca)
      local k = (cr + cg + cb) / (shirt[1] + shirt[2] + shirt[3] + 0.001)
      return math.min(1, h[1] * k), math.min(1, h[2] * k), math.min(1, h[3] * k), ca
    end)
  end
  if spec.vest then
    local v = spec.vest
    l:recolor(0, 0, 23, 23, function(cr, cg, cb, ca, x)
      if x <= 9 or x >= 14 then return v[1], v[2], v[3], ca end
      return cr, cg, cb, ca
    end)
  end
  if spec.ermine then
    for y = 18, 23 do
      for x = 0, 23 do
        if l:opaque(x, y) and not Raster.inEllipse(x, y, 12, 28.4, 11.5, 7.2) then l:set(x, y, P.white) end
      end
    end
    for _, p in ipairs({{5, 21}, {9, 20}, {15, 20}, {19, 21}}) do l:set(p[1], p[2], INK) end
  end
  return l
end

local function drawHat(r, hat)
  local t, c = hat.type, hat.c or P.red
  local c2 = hat.c2 or P.shade(c, 0.7)
  local dk = P.shade(c, 0.72)
  if t == "cap" then
    r:ellipse(12, 7.6, 7, 3.8, c, function(_, y) return y <= 7 end)
    r:rect(5, 7, 14, 1, c); r:rect(6, 8, 12, 1, dk); r:set(12, 4, dk)
  elseif t == "fedora" then
    r:rect(7, 2, 10, 5, c); r:clear(7, 2); r:clear(16, 2); r:rect(11, 2, 2, 1, dk)
    r:rect(7, 5, 10, 1, c2)
    r:rect(3, 6, 18, 1, c); r:rect(5, 7, 14, 1, dk)
  elseif t == "tophat" then
    r:rect(8, 0, 8, 6, c); r:rect(8, 4, 8, 1, c2)
    r:rect(5, 6, 14, 1, c); r:rect(6, 7, 12, 1, dk)
  elseif t == "beret" then
    r:ellipse(11, 5.6, 7.6, 2.8, c); r:set(12, 2, c); r:rect(6, 7, 12, 1, dk)
    if hat.feather then
      for _, p in ipairs({{16, 4}, {17, 3}, {18, 2}, {19, 1}, {20, 0}, {17, 4}, {18, 3}, {19, 2}}) do
        r:set(p[1], p[2], hat.feather)
      end
    end
  elseif t == "beanie" or t == "earflap" then
    r:ellipse(12, 8.2, 7, 5.6, c, function(_, y) return y <= 8 end)
    r:rect(5, 7, 14, 2, c2)
    if t == "beanie" then
      r:ellipse(12, 2.4, 2, 1.8, c2)
    else
      r:rect(4, 9, 3, 6, c); r:rect(17, 9, 3, 6, c)
      for _, p in ipairs({{8, 4}, {12, 3}, {15, 5}, {10, 6}, {5, 11}, {18, 12}}) do r:set(p[1], p[2], dk) end
    end
  elseif t == "alpine" then
    r:rect(8, 2, 8, 5, c); r:clear(8, 2); r:clear(15, 2); r:rect(11, 2, 2, 1, dk)
    r:rect(8, 5, 8, 1, c2)
    r:rect(4, 6, 16, 1, c); r:rect(5, 7, 14, 1, dk)
    local f = hat.feather or P.white
    for _, p in ipairs({{16, 4}, {17, 3}, {17, 2}, {18, 1}, {18, 0}, {19, 0}}) do r:set(p[1], p[2], f) end
  elseif t == "scarf" then
    r:ellipse(12, 10, 7.6, 7.2, c, function(_, y) return y <= 9 end)
    r:rect(5, 9, 2, 9, c); r:rect(17, 9, 2, 9, c)
    r:ellipse(12, 19.6, 2.4, 1.6, c); r:set(10, 21, c); r:set(14, 21, c)
    for _, p in ipairs({{9, 5}, {13, 4}, {16, 7}, {7, 7}, {11, 7}, {6, 11}, {17, 13}, {6, 15}, {18, 10}}) do
      r:set(p[1], p[2], c2)
    end
  elseif t == "tiara" then
    local g = P.gold
    r:rect(8, 5, 8, 1, g); r:set(9, 4, g); r:set(14, 4, g); r:rect(11, 3, 2, 2, g); r:set(11, 4, c2)
  elseif t == "crown" then
    local g, gd = P.gold, P.goldDark
    r:rect(7, 3, 10, 3, g); r:rect(7, 5, 10, 1, gd)
    for _, x in ipairs({7, 11, 12, 16}) do r:set(x, 2, g); r:set(x, 1, g) end
    r:set(9, 2, g); r:set(14, 2, g)
    r:set(9, 4, c2); r:set(12, 3, P.red); r:set(14, 4, c2)
  elseif t == "musketeer" then
    r:ellipse(12, 5.2, 5.6, 3.2, c, function(_, y) return y <= 6 end)
    r:ellipse(12, 7, 10.5, 1.7, c); r:rect(6, 6, 12, 1, c2)
    local f = hat.feather or P.white
    r:ellipse(17.5, 3, 3, 1.4, f); r:ellipse(20.5, 2.2, 1.8, 1.4, f); r:set(15, 4, f)
  elseif t == "hood" then
    for y = 0, 20 do
      local hw = y < 9 and (1 + y * 0.75) or 7.6
      for x = 0, 23 do
        if x + 0.5 >= 12 - hw and x + 0.5 <= 12 + hw and not Raster.inEllipse(x, y, 12, 12.8, 5.2, 6.6) then
          r:set(x, y, c)
        end
      end
    end
    for _, p in ipairs({{11, 3}, {13, 6}, {7, 10}, {17, 14}, {6, 16}, {16, 9}}) do r:set(p[1], p[2], c2) end
  elseif t == "turban" then
    r:ellipse(12, 6.5, 7.6, 4.2, c, function(_, y) return y <= 8 end)
    for y = 2, 8 do
      for x = 4, 20 do
        if (x - y) % 4 == 0 and Raster.inEllipse(x, y, 12, 6.5, 7.6, 4.2) then r:set(x, y, c2) end
      end
    end
    r:set(12, 5, P.gold); r:set(12, 4, P.gold); r:set(12, 3, P.red)
  elseif t == "nightcap" then
    local spans = {{16, 21}, {13, 20}, {11, 19}, {9, 18}, {8, 17}, {7, 17}}
    for y, s in ipairs(spans) do
      for x = s[1], s[2] do r:set(x, y, (y % 2 == 0) and c or c2) end
    end
    r:rect(6, 7, 12, 2, P.white)
    r:ellipse(21.5, 3.5, 1.6, 1.6, P.white)
  elseif t == "chef" then
    local w, wd = P.white, P.creamDark
    r:ellipse(9, 3.5, 3, 3, w); r:ellipse(15, 3.5, 3, 3, w); r:ellipse(12, 2.8, 3.2, 2.8, w)
    r:rect(7, 5, 10, 3, w); r:rect(7, 7, 10, 1, wd); r:set(10, 3, wd); r:set(14, 3, wd)
  elseif t == "sailor" then
    r:ellipse(12, 4.6, 7.6, 2.6, P.white); r:rect(6, 5, 12, 2, P.navy); r:rect(7, 7, 10, 1, INK)
    r:set(11, 5, P.gold); r:set(12, 5, P.gold)
  elseif t == "headband" then
    r:rect(6, 8, 12, 2, c); r:set(18, 9, c); r:set(19, 10, c); r:set(19, 8, c)
  elseif t == "bandana" then
    r:ellipse(12, 8.4, 6.9, 4.8, c, function(_, y) return y <= 8 end)
    r:set(18, 7, c); r:set(19, 6, c); r:set(19, 8, c); r:set(20, 9, c)
    for _, p in ipairs({{9, 5}, {13, 4}, {15, 6}, {8, 7}, {12, 7}, {16, 8}}) do r:set(p[1], p[2], c2) end
  end
end

-- Ritratto 24x24 con contorno, a partire da una descrizione.
local function face(spec)
  local r = Raster.new(24, 24)
  local skin, skinD = spec.skin or P.skin, spec.skinDark or P.skinDark
  local hair, style = spec.hair, spec.hairStyle
  local shirt = spec.shirt or P.blue
  local mouthC = P.redDark

  if hair and style == "long" then r:ellipse(12, 13, 8, 9, hair) end
  if hair and style == "updo" then r:ellipse(12, 5, 6.5, 5.5, hair) end
  if hair and style == "bun" then r:ellipse(12, 2.8, 3, 2.6, hair) end

  r:blit(shirtLayer(spec, shirt), 0, 0)
  r:rect(10, 17, 4, 3, skinD)

  r:ellipse(12, 11.5, 6, 7, skinD)
  r:ellipse(11.6, 11.2, 5.6, 6.8, skin)
  r:rect(5, 11, 1, 2, skin); r:rect(18, 11, 1, 2, skinD)

  if hair then
    if style == "short" or style == "side" or style == "long" or style == "updo" or style == "bun" then
      r:ellipse(12, 9.5, 6.6, 6, hair, function(_, y) return y <= 6 end)
      r:rect(6, 7, 1, 3, hair); r:rect(17, 7, 1, 3, hair)
      if style == "side" then
        r:rect(12, 7, 5, 1, hair); r:set(16, 8, hair)
      else
        r:rect(8, 7, 2, 1, hair); r:rect(14, 7, 2, 1, hair)
      end
      if style == "long" then r:rect(5, 8, 2, 10, hair); r:rect(17, 8, 2, 10, hair) end
    elseif style == "bowl" then
      r:ellipse(12, 9.5, 6.8, 6.2, hair, function(_, y) return y <= 8 end)
    elseif style == "curly" then
      for _, c in ipairs({{7, 7.5}, {9, 5}, {12, 4.2}, {15, 5}, {17, 7.5}, {6.5, 10}, {17.5, 10}}) do
        r:ellipse(c[1], c[2], 2.6, 2.4, hair)
      end
      r:ellipse(10, 7.5, 1.6, 1.4, hair); r:ellipse(14, 7.5, 1.6, 1.4, hair)
    elseif style == "spiky" then
      r:ellipse(12, 9.5, 6.6, 6, hair, function(_, y) return y <= 7 end)
      for i, x in ipairs({7, 10, 13, 16}) do
        r:rect(x, 2, 2, 2, hair); r:set(x + (i % 2), 1, hair)
      end
    elseif style == "bald" then
      r:rect(6, 9, 1, 4, hair); r:rect(17, 9, 1, 4, hair)
      r:set(9, 6, P.shade(skin, 1.35)); r:set(10, 6, P.shade(skin, 1.35))
    end
  end

  -- occhi e sopracciglia
  local eyes = spec.eyes or "normal"
  if eyes == "normal" then
    r:rect(9, 12, 1, 2, INK); r:rect(14, 12, 1, 2, INK)
  elseif eyes == "wide" then
    r:rect(8, 12, 1, 2, P.white); r:rect(9, 12, 1, 2, INK)
    r:rect(15, 12, 1, 2, P.white); r:rect(14, 12, 1, 2, INK)
  elseif eyes == "sleepy" then
    r:rect(8, 13, 2, 1, INK); r:rect(14, 13, 2, 1, INK)
  elseif eyes == "squint" then
    for _, p in ipairs({{8, 13}, {9, 12}, {10, 13}, {13, 13}, {14, 12}, {15, 13}}) do r:set(p[1], p[2], INK) end
  elseif eyes == "small" then
    r:set(9, 12, INK); r:set(14, 12, INK)
  end
  local browC = (hair and style ~= "bald") and P.shade(hair, 0.7) or INK
  if spec.brows == "angry" then
    for _, p in ipairs({{8, 9}, {9, 10}, {15, 9}, {14, 10}}) do r:set(p[1], p[2], browC) end
  elseif spec.brows == "raised" then
    for _, p in ipairs({{8, 9}, {9, 9}, {14, 9}, {15, 9}}) do r:set(p[1], p[2], browC) end
  else
    for _, p in ipairs({{8, 10}, {9, 10}, {14, 10}, {15, 10}}) do r:set(p[1], p[2], browC) end
  end

  -- naso e guance
  if spec.redNose then
    r:ellipse(11.8, 15, 1.8, 1.4, P.red); r:set(11, 14, P.pinkLight)
  else
    r:set(12, 14, skinD); r:rect(11, 15, 2, 1, skinD)
  end
  if spec.cheeks then r:set(8, 15, P.pink); r:set(15, 15, P.pink) end

  -- barba, baffi, bocca
  if spec.beard then r:ellipse(12, 16, 6.5, 5.2, spec.beard, function(_, y) return y >= 15 end) end
  local mouth = spec.mouth or "flat"
  if mouth == "smile" then
    r:rect(10, 17, 4, 1, mouthC)
    if not spec.mustache then r:set(9, 16, mouthC); r:set(14, 16, mouthC) end
  elseif mouth == "flat" then
    r:rect(10, 17, 4, 1, mouthC)
  elseif mouth == "grin" then
    r:rect(10, 17, 4, 1, P.white); r:set(9, 17, mouthC); r:set(14, 17, mouthC); r:rect(10, 18, 4, 1, mouthC)
  elseif mouth == "lips" then
    r:rect(10, 17, 4, 1, P.red); r:rect(11, 16, 2, 1, P.red)
  elseif mouth == "o" then
    r:rect(11, 17, 2, 2, mouthC)
  elseif mouth == "frown" then
    r:rect(10, 17, 4, 1, mouthC); r:set(9, 18, mouthC); r:set(14, 18, mouthC)
  end
  if spec.mustache then
    r:rect(9, 16, 6, 1, spec.mustache)
    if spec.bigMustache then r:rect(8, 16, 8, 1, spec.mustache); r:rect(10, 15, 4, 1, spec.mustache) end
  end

  -- occhiali
  local gl = spec.glasses
  if gl == "round" or gl == "square" then
    for _, ox in ipairs({7, 13}) do
      r:frame(ox, 11, 4, 4, INK)
      if gl == "round" then r:clear(ox, 11); r:clear(ox + 3, 11); r:clear(ox, 14); r:clear(ox + 3, 14) end
    end
    r:rect(11, 12, 2, 1, INK)
    if gl == "round" then
      for _, p in ipairs({{7, 11}, {10, 11}, {7, 14}, {10, 14}, {13, 11}, {16, 11}, {13, 14}, {16, 14}}) do
        r:set(p[1], p[2], skin)
      end
    end
  elseif gl == "sun" then
    r:rect(7, 11, 4, 3, INK); r:rect(13, 11, 4, 3, INK); r:rect(11, 11, 2, 1, INK)
    r:set(8, 12, P.panelLight); r:set(14, 12, P.panelLight)
  elseif gl == "mono" then
    r:frame(13, 11, 4, 4, P.gold); r:set(16, 15, P.gold); r:set(17, 16, P.gold); r:set(17, 17, P.gold)
  elseif gl == "mask" then
    r:rect(6, 11, 12, 3, INK); r:rect(8, 12, 2, 1, P.white); r:rect(14, 12, 2, 1, P.white)
    r:set(9, 12, INK); r:set(14, 12, INK)
  end

  if spec.hat then drawHat(r, spec.hat) end

  -- accessori sul busto
  if spec.collar then
    for _, p in ipairs({{9, 19}, {10, 19}, {10, 20}, {13, 19}, {14, 19}, {13, 20}}) do r:set(p[1], p[2], P.white) end
  end
  if spec.tie then r:rect(11, 19, 2, 1, P.shade(spec.tie, 0.7)); r:rect(11, 20, 2, 4, spec.tie) end
  if spec.bowtie then
    r:rect(9, 19, 2, 2, spec.bowtie); r:rect(13, 19, 2, 2, spec.bowtie); r:rect(11, 19, 2, 1, P.shade(spec.bowtie, 0.7))
  end
  if spec.chain then
    for _, p in ipairs({{8, 20}, {9, 21}, {10, 22}, {11, 22}, {12, 22}, {13, 22}, {14, 21}, {15, 20}}) do
      r:set(p[1], p[2], P.gold)
    end
  end
  if spec.earrings then r:set(5, 14, P.gold); r:set(18, 14, P.gold) end
  if spec.apron then r:rect(8, 20, 8, 4, P.white); r:set(8, 19, P.white); r:set(15, 19, P.white) end
  if spec.highcollar then
    local col = P.shade(shirt, 1.25)
    r:rect(6, 16, 3, 5, col); r:rect(15, 16, 3, 5, col); r:set(7, 15, col); r:set(16, 15, col)
  end
  if spec.scarf then r:rect(8, 18, 8, 2, spec.scarf); r:set(14, 20, spec.scarf); r:set(15, 21, spec.scarf) end
  if spec.split then
    r:recolor(12, 0, 23, 23, function(cr, cg, cb, ca)
      return cr + (P.cyan[1] - cr) * 0.35, cg + (P.cyan[2] - cg) * 0.35, cb + (P.cyan[3] - cb) * 0.35, ca
    end)
  end

  r:outline(INK)
  return r
end
Sprites.face = face

local HORSE = {
  "...........b..b.....",
  "..........bb.bb.....",
  ".........bbbcbbc....",
  "........bbbbcccc....",
  ".......bbbbbbcccc...",
  "......bbkbbbbbcccc..",
  ".....bbbbbgbbbbcccc.",
  "....bbbbbgbbbbbBcccc",
  "...bbbbbgbbbbbbBcccc",
  "..bbbbbgbbbbbbbBBccc",
  ".bbbbbgbbbbbbbbbBccc",
  "bbbbbgbbbbbbbbbbBccc",
  "bbbgggggbbBbbbbbBccc",
  "nbbbbbbbbBBbbbbbBccc",
  "bbbbbbbbBB.bbbbbBccc",
  ".BBBBBBB...bbbbbBccc",
  "...........bbbbbBccc",
  "..........bbbbbbBccc",
  ".........bbbbbbbBccc",
  "........bbbbbbbbBBcc",
  ".......bbbbbbbbbbBcc",
  "......bbbbbbbbbbbBBc",
}

local function figure(card)
  local sc = P.suit[card.suit]
  if card.rank == 8 then
    local r = Raster.new(24, 24)
    r:map(HORSE, {b = P.brown, B = P.brownDark, c = sc.main, k = INK, n = P.ink, g = P.gold}, 2, 1)
    r:outline(INK)
    return r
  elseif card.rank == 9 then
    return face({hair = P.hairBrown, hairStyle = "bowl", hat = {type = "beret", c = sc.dark, feather = sc.light},
                 shirt = sc.main, collar = true, mouth = "smile", cheeks = true})
  end
  return face({hair = P.hairGray, hairStyle = "short", beard = P.hairGray, mustache = P.hairGray,
               hat = {type = "crown", c2 = sc.light}, shirt = sc.main, ermine = true, mouth = "flat"})
end

---------------------------------------------------------------- carte

local LC, CC, RC = 11, 16, 22
local LAYOUT = {
  [2] = {{CC, 14}, {CC, 37}},
  [3] = {{CC, 11}, {CC, 25}, {CC, 39}},
  [4] = {{LC, 14}, {RC, 14}, {LC, 37}, {RC, 37}},
  [5] = {{LC, 11}, {RC, 11}, {CC, 25}, {LC, 39}, {RC, 39}},
  [6] = {{LC, 10}, {RC, 10}, {LC, 25}, {RC, 25}, {LC, 40}, {RC, 40}},
  [7] = {{LC, 10}, {RC, 10}, {CC, 19}, {LC, 29}, {RC, 29}, {LC, 40}, {RC, 40}},
}

local RANK_LABEL = {"1", "2", "3", "4", "5", "6", "7", "C", "F", "R"}

local function cardBase(fill)
  local r = Raster.new(Sprites.CARD_W, Sprites.CARD_H)
  r:rect(1, 1, 32, 50, fill)
  return r
end

local function roundAndOutline(r, w, h)
  for _, p in ipairs({{1, 1}, {w - 2, 1}, {1, h - 2}, {w - 2, h - 2}}) do r:clear(p[1], p[2]) end
  r:outline(INK)
end

local function cardFace(card)
  local W, H = Sprites.CARD_W, Sprites.CARD_H
  local r = cardBase(P.cream)
  r:rect(2, 1, 30, 1, P.white)
  r:rect(32, 2, 1, 48, P.creamDark)
  r:rect(2, 50, 30, 1, P.creamDark)
  local sc = P.suit[card.suit]
  local cols = suitColors(card.suit)

  -- indici negli angoli
  local glyph = Font.body(Font.SMALL, RANK_LABEL[card.rank])
  local gw = #glyph[1]
  local ink = {["#"] = sc.dark}
  r:map(glyph, ink, 2, 2)
  r:map(PIP_SMALL[card.suit], cols, 2, 8)
  r:map(glyph, ink, W - 2 - gw, H - 2 - 5, {flip = true})
  r:map(PIP_SMALL[card.suit], cols, W - 2 - 5, H - 8 - 5, {flip = true})

  if card.rank == 1 then
    drawPip(r, card.suit, 17, 26, 2)
  elseif card.rank <= 7 then
    for _, p in ipairs(LAYOUT[card.rank]) do drawPip(r, card.suit, p[1], p[2], 1) end
  else
    r:rect(4, 13, 26, 26, P.mix(P.cream, sc.light, 0.45))
    r:frame(4, 13, 26, 26, sc.dark)
    r:blit(figure(card), 5, 14)
    r:map(PIP_SMALL[card.suit], cols, 14, 5)
    r:map(PIP_SMALL[card.suit], cols, W - 14 - 5, H - 5 - 5, {flip = true})
  end
  roundAndOutline(r, W, H)
  return r
end

local function cardBack()
  local W, H = Sprites.CARD_W, Sprites.CARD_H
  local r = cardBase(P.redDark)
  for y = 4, 47 do
    for x = 4, 29 do
      if (x + y) % 6 == 0 or (x - y) % 6 == 0 then r:set(x, y, P.red) end
    end
  end
  r:frame(3, 3, 28, 46, P.gold)
  r:ellipse(17, 26, 8, 10, P.gold)
  r:ellipse(17, 26, 6.8, 8.8, P.redDark)
  r:map(Font.body(Font.BIG, "B"), {["#"] = P.gold}, 15, 23)
  roundAndOutline(r, W, H)
  return r
end

---------------------------------------------------------------- emblemi dei jolly

local E = {}

local function outlined(r) r:outline(INK); return r end

local function suitEmblem(s)
  local rows = PIP[s]
  local r = Raster.new(#rows[1] + 2, #rows + 2)
  r:map(rows, suitColors(s), 1, 1)
  return outlined(r)
end
E.suit1 = function() return suitEmblem(1) end
E.suit2 = function() return suitEmblem(2) end
E.suit3 = function() return suitEmblem(3) end
E.suit4 = function() return suitEmblem(4) end

E.moneybag = function()
  local r = Raster.new(11, 11)
  r:map({".d...d.", "..ddd..", "...t...", "..ttt..", ".ttttt.", "ttthttt", "tthhhtt", "ttthttt", ".ttttt."},
        {d = P.brownDark, t = P.tan, h = P.gold}, 2, 1)
  return outlined(r)
end

E.zero = function()
  local r = Raster.new(9, 10)
  r:map({".ggggg.", "gg...gg", "gg..ggg", "gg.g.gg", "ggg..gg", "gg...gg", "gg...gg", ".ggggg."},
        {g = P.cyan}, 1, 1)
  return outlined(r)
end

E.twins = function()
  local r = Raster.new(12, 11)
  local function card(x, y, c)
    r:rect(x, y, 7, 9, INK); r:rect(x + 1, y + 1, 5, 7, P.cream)
    r:set(x + 3, y + 3, c); r:rect(x + 2, y + 4, 3, 1, c); r:set(x + 3, y + 5, c)
  end
  card(0, 0, P.red); card(5, 2, P.blue)
  return r
end

E.clock = function()
  local r = Raster.new(11, 11)
  r:ellipse(5.5, 5.5, 4.6, 4.6, P.red)
  r:ellipse(5.5, 5.5, 3.6, 3.6, P.cream)
  r:rect(5, 3, 1, 3, INK); r:rect(6, 5, 2, 1, INK)
  r:rect(1, 1, 2, 1, P.gold); r:rect(8, 1, 2, 1, P.gold)
  return outlined(r)
end

E.crystal = function()
  local r = Raster.new(11, 11)
  r:ellipse(5.5, 4.3, 3.8, 3.8, P.purple)
  r:ellipse(5.1, 3.9, 2.9, 2.9, P.mix(P.purple, P.cyan, 0.5))
  r:set(3, 2, P.white); r:set(3, 3, P.white); r:set(4, 2, P.white)
  r:set(6, 5, P.pink)
  r:rect(3, 8, 5, 1, P.goldDark); r:rect(2, 9, 7, 1, P.gold)
  return outlined(r)
end

E.flask = function()
  local r = Raster.new(9, 11)
  r:set(4, 1, P.brown)
  r:rect(3, 2, 3, 2, P.green)
  r:ellipse(4.5, 6.6, 3.4, 3, P.greenDark)
  r:set(3, 5, P.mix(P.green, P.white, 0.4))
  for y = 7, 10 do
    for x = 0, 8 do
      if r:opaque(x, y) then r:set(x, y, (x + y) % 2 == 0 and P.tan or P.brown) end
    end
  end
  return outlined(r)
end

E.card = function()
  local r = Raster.new(9, 11)
  r:rect(1, 1, 7, 9, P.cream)
  r:set(3, 4, P.red); r:set(5, 4, P.red); r:rect(3, 5, 3, 1, P.red); r:set(4, 6, P.red)
  r:set(2, 2, P.redDark)
  return outlined(r)
end

E.glass = function()
  local r = Raster.new(9, 11)
  r:ellipse(4.5, 3.8, 3.4, 2.9, P.glass)
  r:ellipse(4.5, 3.8, 3.4, 2.9, P.redDark, function(_, y) return y >= 4 end)
  r:rect(4, 7, 1, 2, P.glass); r:rect(2, 9, 5, 1, P.glass)
  r:set(2, 2, P.white)
  return outlined(r)
end

E.coins = function()
  local r = Raster.new(11, 11)
  for i = 0, 3 do
    local y = 8 - i * 2
    r:rect(1, y, 9, 2, P.goldDark); r:rect(1, y, 9, 1, P.gold)
  end
  r:ellipse(5.5, 2.5, 4.5, 1.6, P.gold)
  r:set(3, 2, P.white)
  return outlined(r)
end

E.flame = function()
  local r = Raster.new(11, 11)
  r:map({"....o....", "...oo....", "...ooy...", "..ooyyo..", ".ooyyyoo.", ".oyyyyyo.", ".oyywyyo.", "..oyyyo..", "...ooo..."},
        {o = P.orange, y = P.gold, w = P.white}, 1, 1)
  return outlined(r)
end

E.book = function()
  local r = Raster.new(11, 11)
  r:rect(2, 1, 7, 9, P.red); r:rect(1, 1, 2, 9, P.redDark); r:rect(8, 2, 1, 7, P.cream)
  r:rect(4, 3, 3, 2, P.gold)
  return outlined(r)
end

E.arrows = function()
  local r = Raster.new(11, 11)
  for _, p in ipairs({{2, 0}, {1, 1}, {2, 1}, {3, 1}, {0, 2}, {1, 2}, {2, 2}, {3, 2}, {4, 2}}) do
    r:set(1 + p[1], 1 + p[2], P.green)
  end
  r:rect(3, 4, 1, 6, P.green)
  r:rect(7, 1, 1, 6, P.red)
  for _, p in ipairs({{4, 6}, {5, 6}, {6, 6}, {7, 6}, {8, 6}, {5, 7}, {6, 7}, {7, 7}, {6, 8}}) do
    r:set(1 + p[1], 1 + p[2], P.red)
  end
  return outlined(r)
end

E.palette = function()
  local r = Raster.new(12, 10)
  r:ellipse(5.5, 5, 5, 3.8, P.tan)
  r:clear(7, 6)
  r:set(3, 4, P.red); r:set(5, 3, P.blue); r:set(3, 6, P.green)
  r:set(10, 1, P.brown); r:set(9, 2, P.brown); r:set(8, 3, P.hairGray); r:set(7, 4, P.gold)
  return outlined(r)
end

E.trophy = function()
  local r = Raster.new(11, 11)
  r:rect(3, 1, 5, 4, P.gold); r:ellipse(5.5, 4.5, 2.5, 2, P.gold)
  for _, p in ipairs({{2, 1}, {1, 1}, {1, 2}, {2, 3}, {8, 1}, {9, 1}, {9, 2}, {8, 3}}) do r:set(p[1], p[2], P.gold) end
  r:rect(5, 6, 1, 2, P.goldDark); r:rect(3, 8, 5, 2, P.goldDark)
  r:set(4, 2, P.white)
  return outlined(r)
end

E.buoy = function()
  local r = Raster.new(11, 11)
  for y = 0, 10 do
    for x = 0, 10 do
      if Raster.inEllipse(x, y, 5.5, 5.5, 4.6, 4.6) and not Raster.inEllipse(x, y, 5.5, 5.5, 2.1, 2.1) then
        local a = math.atan2(y + 0.5 - 5.5, x + 0.5 - 5.5)
        local seg = floor((a + math.pi) / (math.pi / 4)) % 2
        r:set(x, y, seg == 0 and P.red or P.white)
      end
    end
  end
  return outlined(r)
end

E.mirror = function()
  local r = Raster.new(9, 11)
  r:ellipse(4.5, 4, 3.4, 3.4, P.gold)
  r:ellipse(4.5, 4, 2.4, 2.4, P.glass)
  r:set(3, 3, P.white); r:set(3, 4, P.white)
  r:rect(4, 7, 1, 3, P.goldDark)
  return outlined(r)
end

E.compact = function()
  local r = Raster.new(11, 11)
  r:ellipse(5.5, 3.8, 4, 3, P.pink)
  r:ellipse(5.5, 3.8, 3, 2.1, P.glass)
  r:set(4, 3, P.white)
  r:rect(2, 7, 7, 1, P.goldDark)
  r:ellipse(5.5, 8.5, 4, 1.6, P.pink)
  return outlined(r)
end

E.plusminus = function()
  local r = Raster.new(10, 11)
  r:rect(4, 1, 2, 6, P.green); r:rect(1, 3, 8, 2, P.green)
  r:rect(1, 8, 8, 2, P.red)
  return outlined(r)
end

---------------------------------------------------------------- jolly

local JOKER_LOOK = {
  tesoriere = {emblem = "suit4", face = {hair = P.hairGray, hairStyle = "bald", glasses = "round",
    mustache = P.hairGray, shirt = P.white, vest = P.greenDark, mouth = "smile"}},
  coppiere = {emblem = "suit3", face = {hair = P.hairBrown, hairStyle = "curly", shirt = P.red,
    collar = true, cheeks = true, mouth = "smile"}},
  spadaccino = {emblem = "suit2", face = {hair = P.hairBlack, hairStyle = "long", skin = P.skinTan,
    skinDark = P.skinTanDark, hat = {type = "musketeer", c = P.blueDark, c2 = P.gold, feather = P.white},
    mustache = P.hairBlack, shirt = P.blue, collar = true, mouth = "flat", brows = "angry"}},
  boscaiolo = {emblem = "suit1", face = {hair = P.hairBrown, hat = {type = "earflap", c = P.red, c2 = P.redDark},
    beard = P.hairBrown, mustache = P.hairBrown, shirt = P.red, plaid = true, mouth = "smile"}},
  avido = {emblem = "moneybag", face = {hair = P.hairBlack, hairStyle = "bald", eyes = "small",
    brows = "angry", mouth = "grin", shirt = P.purple, chain = true}},
  zero = {emblem = "zero", face = {hair = P.hairBlonde, hairStyle = "bowl", eyes = "wide", mouth = "o",
    shirt = P.teal}},
  gemello = {emblem = "twins", face = {hair = P.orange, hairStyle = "spiky", mouth = "smile",
    shirt = P.red, half = P.blue, cheeks = true}},
  ritardatario = {emblem = "clock", face = {hair = P.hairBrown, hairStyle = "short",
    hat = {type = "nightcap", c = P.blue, c2 = P.white}, eyes = "sleepy", mouth = "o", shirt = P.blue, stripes = true}},
  indovino = {emblem = "crystal", face = {hat = {type = "hood", c = P.purple, c2 = P.gold},
    beard = P.hairGray, mustache = P.hairGray, eyes = "wide", shirt = P.purple}},
  oste = {emblem = "flask", face = {hair = P.hairBlack, hat = {type = "bandana", c = P.red, c2 = P.white},
    mustache = P.hairBlack, bigMustache = true, cheeks = true, mouth = "smile", shirt = P.cream, apron = true,
    skin = P.skinTan, skinDark = P.skinTanDark}},
  baro = {emblem = "card", face = {hair = P.hairBlack, hairStyle = "short",
    hat = {type = "fedora", c = P.hairBlack, c2 = P.red}, glasses = "mask", mustache = P.hairBlack,
    mouth = "grin", shirt = P.panelLight, collar = true, tie = P.red}},
  sommelier = {emblem = "glass", face = {hair = P.hairBrown, hairStyle = "short",
    hat = {type = "beret", c = P.redDark}, mustache = P.hairBrown, eyes = "squint", mouth = "smile",
    shirt = P.hairBlack, bowtie = P.red}},
  banchiere = {emblem = "coins", face = {hair = P.hairGray, hairStyle = "short",
    hat = {type = "tophat", c = P.hairBlack, c2 = P.gold}, glasses = "mono", mustache = P.hairGray,
    bigMustache = true, shirt = P.greenDark, collar = true, tie = P.gold}},
  serie = {emblem = "flame", face = {hair = P.hairBlack, hairStyle = "short", hat = {type = "headband", c = P.red},
    mouth = "grin", eyes = "wide", shirt = P.orange, skin = P.skinTan, skinDark = P.skinTanDark}},
  collezionista = {emblem = "book", face = {hair = P.hairGray, hairStyle = "side", glasses = "square",
    mouth = "smile", shirt = P.brown, bowtie = P.green}},
  ribaltone = {emblem = "arrows", face = {hair = P.purple, hairStyle = "spiky", eyes = "wide",
    brows = "raised", mouth = "grin", shirt = P.gold}},
  ritrattista = {emblem = "palette", face = {hair = P.hairBrown, hairStyle = "long",
    hat = {type = "beret", c = P.hairBlack}, mustache = P.hairBrown, mouth = "smile", shirt = P.white, scarf = P.red}},
  cappotto = {emblem = "trophy", face = {hair = P.hairBlack, hairStyle = "short",
    hat = {type = "fedora", c = P.hairGray, c2 = P.hairBlack}, mouth = "smile", shirt = P.brownDark,
    highcollar = true}},
  salvagente = {emblem = "buoy", face = {hair = P.hairGray, hairStyle = "short", hat = {type = "sailor"},
    beard = P.white, mustache = P.white, mouth = "smile", shirt = P.navy}},
  specchio = {emblem = "mirror", face = {hair = P.hairGray, hairStyle = "bun", mouth = "lips",
    earrings = true, shirt = P.cyan, split = true}},
  specchietto = {emblem = "compact", face = {hair = P.pink, hairStyle = "updo", glasses = "sun",
    mouth = "lips", earrings = true, shirt = P.purple}},
  ripensamento = {emblem = "plusminus", face = {hair = P.hairBrown, hairStyle = "side", eyes = "wide",
    brows = "raised", mouth = "frown", shirt = P.cyan}},
}

local function jokerCard(def)
  local look = JOKER_LOOK[def.id] or {emblem = "plusminus", face = {hair = P.hairBrown, hairStyle = "short"}}
  local W, H = Sprites.JOKER_W, Sprites.JOKER_H
  local rc = P.rarity[def.rarity] or P.rarity.comune
  local r = Raster.new(W, H)
  r:rect(1, 1, 28, 40, rc)
  r:rect(1, 1, 28, 1, P.shade(rc, 1.3)); r:rect(1, 1, 1, 40, P.shade(rc, 1.3))
  r:rect(1, 40, 28, 1, P.shade(rc, 0.7)); r:rect(28, 1, 1, 40, P.shade(rc, 0.7))
  local bg = P.mix(P.ink, rc, 0.3)
  r:rect(3, 3, 24, 24, bg)
  r:ellipse(15, 13, 10, 9, P.mix(bg, P.white, 0.08))
  r:rect(3, 27, 24, 1, P.shade(rc, 0.6))
  r:rect(3, 28, 24, 11, P.mix(P.black, rc, 0.18))
  r:blit(face(look.face), 3, 3)
  local e = E[look.emblem]()
  r:blit(e, 3 + floor((24 - e.w) / 2), 28 + floor((11 - e.h) / 2))
  if def.rarity == "raro" then
    for _, p in ipairs({{2, 2}, {27, 2}, {2, 39}, {27, 39}}) do r:set(p[1], p[2], P.white) end
  end
  roundAndOutline(r, W, H)
  return r
end

---------------------------------------------------------------- bot

local BOTS = {
  -- Zio Gino
  {hair = P.hairGray, hairStyle = "short", hat = {type = "cap", c = P.brown}, mustache = P.hairGray,
   bigMustache = true, mouth = "smile", shirt = P.white, vest = P.brownDark},
  -- Nonna Pina
  {hair = P.hairGray, hat = {type = "scarf", c = P.red, c2 = P.white}, glasses = "round", cheeks = true,
   mouth = "smile", shirt = P.purple},
  -- Il Geometra
  {hair = P.hairBlack, hairStyle = "side", glasses = "square", mouth = "flat", shirt = P.white,
   collar = true, tie = P.blue},
  -- Don Peppe
  {hair = P.hairBlack, hairStyle = "short", hat = {type = "fedora", c = P.hairBlack, c2 = P.hairGray},
   mustache = P.hairBlack, bigMustache = true, brows = "angry", mouth = "flat", shirt = P.panel, collar = true,
   skin = P.skinTan, skinDark = P.skinTanDark},
  -- La Contessa
  {hair = P.hairRed, hairStyle = "updo", hat = {type = "tiara", c2 = P.pink}, mouth = "lips",
   earrings = true, shirt = P.pink},
  -- Bepi
  {hair = P.hairBrown, hat = {type = "alpine", c = P.greenDark, c2 = P.red, feather = P.white},
   beard = P.hairBrown, mustache = P.hairBrown, redNose = true, cheeks = true, mouth = "smile",
   shirt = P.red, plaid = true},
  -- Tonino
  {hair = P.hairBlack, hairStyle = "curly", glasses = "sun", mouth = "grin", chain = true, shirt = P.teal,
   skin = P.skinTan, skinDark = P.skinTanDark},
}

---------------------------------------------------------------- piccole icone

local HEART = {".rr.rr.", "rlrrrrr", "rrrrrrr", ".rrrrr.", "..rrr..", "...r..."}

local function heart(full)
  local r = Raster.new(9, 8)
  if full then
    r:map(HEART, {r = P.red, l = P.pinkLight}, 1, 1)
  else
    r:map(HEART, {r = P.panel, l = P.panelLight}, 1, 1)
  end
  return outlined(r)
end

local function coin()
  local r = Raster.new(8, 8)
  r:ellipse(4, 4, 3, 3, P.goldDark)
  r:ellipse(3.8, 3.8, 2.4, 2.4, P.gold)
  r:set(3, 2, P.white)
  return outlined(r)
end

local function suitIcon(s)
  local r = Raster.new(7, 7)
  r:map(PIP_SMALL[s], suitColors(s), 1, 1)
  return outlined(r)
end

local function logo()
  local text = "BISCA"
  local s, gap = 3, 1
  local glyphs, wsum = {}, 0
  for i = 1, #text do
    glyphs[i] = Font.body(Font.BIG, text:sub(i, i))
    wsum = wsum + #glyphs[i][1]
  end
  local gw = wsum + gap * (#text - 1)
  local W, H = gw * s + 7, 7 * s + 7
  local letters = Raster.new(W, H)
  local x = 2
  for _, rows in ipairs(glyphs) do
    for rr = 1, 7 do
      for c = 1, #rows[1] do
        if rows[rr]:sub(c, c) == "#" then
          for dy = 0, s - 1 do
            local yy = 2 + (rr - 1) * s + dy
            local t = (yy - 2) / (7 * s - 1)
            local col = t < 0.5 and P.mix(P.cream, P.gold, t * 2) or P.mix(P.gold, P.orange, (t - 0.5) * 2)
            for dx = 0, s - 1 do letters:set(x + (c - 1) * s + dx, yy, col) end
          end
        end
      end
    end
    x = x + (#rows[1] + gap) * s
  end
  letters:outline(P.redDark, true)
  letters:outline(INK, true)
  local out = Raster.new(W, H)
  local shadow = {0.05, 0.04, 0.08, 1}
  for yy = 0, H - 1 do
    for xx = 0, W - 1 do
      if letters:opaque(xx, yy) then out:set(xx + 3, yy + 3, shadow) end
    end
  end
  out:blit(letters, 0, 0)
  return out
end

local function iconBase()
  local r = Raster.new(16, 16)
  r:rect(1, 1, 9, 13, INK); r:rect(2, 2, 7, 11, P.redDark); r:frame(3, 3, 5, 9, P.gold)
  r:rect(6, 2, 9, 13, INK); r:rect(7, 3, 7, 11, P.cream)
  r:map(PIP_SMALL[4], suitColors(4), 8, 6)
  return r
end

function Sprites.iconImageData(size)
  local base = iconBase()
  local k = math.max(1, floor(size / 16))
  if k == 1 then return base.data end
  return base:scaled(k).data
end

---------------------------------------------------------------- costruzione

function Sprites.buildData()
  local d = {card = {}, joker = {}, bot = {}, suit = {}}
  for id = 1, 40 do d.card[id] = cardFace(Cards.byId[id]).data end
  d.back = cardBack().data
  for _, def in ipairs(Jokers.defs) do d.joker[def.id] = jokerCard(def).data end
  for i, spec in ipairs(BOTS) do d.bot[i] = face(spec).data end
  d.heart, d.heartEmpty, d.coin = heart(true).data, heart(false).data, coin().data
  for s = 1, 4 do d.suit[s] = suitIcon(s).data end
  d.logo = logo().data
  return d
end

local function toImage(data)
  local img = love.graphics.newImage(data)
  img:setFilter("nearest", "nearest")
  return img
end

function Sprites.build()
  local d = Sprites.buildData()
  Sprites.card, Sprites.joker, Sprites.bot, Sprites.suit = {}, {}, {}, {}
  for id, data in pairs(d.card) do Sprites.card[id] = toImage(data) end
  for id, data in pairs(d.joker) do Sprites.joker[id] = toImage(data) end
  for i, data in ipairs(d.bot) do Sprites.bot[i] = toImage(data) end
  for s, data in ipairs(d.suit) do Sprites.suit[s] = toImage(data) end
  Sprites.back = toImage(d.back)
  Sprites.heart, Sprites.heartEmpty, Sprites.coin = toImage(d.heart), toImage(d.heartEmpty), toImage(d.coin)
  Sprites.logo = toImage(d.logo)
  return Sprites
end

return Sprites

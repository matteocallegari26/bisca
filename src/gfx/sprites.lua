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

---------------------------------------------------------------- semi dalle immagini

Sprites.RES = 2
local K = Sprites.RES
local ffi = require("ffi")

-- Toglie lo sfondo (trasparente o bianco) collegato ai bordi e ritaglia
-- l'immagine sul contenuto. Il bianco interno al disegno resta.
function Sprites.cleanSuit(img)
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

-- Adatta un'immagine ritagliata in un quadrato size x size (centrata),
-- con bordi netti (alpha a soglia) per restare pixel art.
function Sprites.fitSuit(img, size)
  local w, h = img:getWidth(), img:getHeight()
  local s = math.min(size / w, size / h)
  local ow, oh = math.max(1, floor(w * s + 0.5)), math.max(1, floor(h * s + 0.5))
  local small = Raster.resampleData(img, 0, 0, w, h, ow, oh)
  small:mapPixel(function(_, _, r, g, b, a)
    if a >= 0.4 then return r, g, b, 1 end
    return 0, 0, 0, 0
  end)
  local out = love.image.newImageData(size, size)
  out:paste(small, floor((size - ow) / 2), floor((size - oh) / 2), 0, 0, ow, oh)
  return out
end

local SUIT_FILES = {"bastoni", "spade", "coppe", "denari"}
local suitArt, suitCache = {}, {}

function Sprites.suitArt(s)
  if suitArt[s] == nil then
    local ok, img = pcall(love.image.newImageData, "assets/semi/" .. SUIT_FILES[s] .. ".png")
    suitArt[s] = ok and Sprites.cleanSuit(img) or false
  end
  return suitArt[s] or nil
end

-- Icona del seme s in un quadrato di lato size (pixel reali). Usa le
-- immagini dei semi; se mancano, la mappa disegnata a mano.
local function suitImage(s, size)
  local key = s .. ":" .. size
  if not suitCache[key] then
    local art = Sprites.suitArt(s)
    if art then
      suitCache[key] = Raster.wrap(Sprites.fitSuit(art, size))
    else
      local rows = PIP[s]
      local r = Raster.new(#rows[1] + 2, #rows + 2)
      r:map(rows, suitColors(s), 1, 1)
      r:outline(INK)
      local big = r:scale2x()
      while big.w * 2 <= size do big = big:scale2x() end
      local out = Raster.new(size, size)
      out:blit(big, floor((size - big.w) / 2), floor((size - big.h) / 2))
      suitCache[key] = out
    end
  end
  return suitCache[key]
end
Sprites.suitImage = suitImage

---------------------------------------------------------------- carte

local CW, CH = Sprites.CARD_W * K, Sprites.CARD_H * K   -- 68 x 104
local PIP_SIZE, ACE_SIZE, CORNER_SIZE = 16, 42, 10
local L2, C2, R2 = 24, 34, 44
local LAYOUT = {
  [2] = {{C2, 26}, {C2, 78}},
  [3] = {{C2, 20}, {C2, 52}, {C2, 84}},
  [4] = {{L2, 26}, {R2, 26}, {L2, 78}, {R2, 78}},
  [5] = {{L2, 20}, {R2, 20}, {C2, 52}, {L2, 84}, {R2, 84}},
  [6] = {{L2, 20}, {R2, 20}, {L2, 52}, {R2, 52}, {L2, 84}, {R2, 84}},
  [7] = {{L2, 18}, {R2, 18}, {C2, 36}, {L2, 54}, {R2, 54}, {L2, 86}, {R2, 86}},
}

local RANK_LABEL = {"1", "2", "3", "4", "5", "6", "7", "C", "F", "R"}

local function hash(x, y, seed)
  local n = math.sin(x * 12.9898 + y * 78.233 + (seed or 0) * 37.719) * 43758.5453
  return n - floor(n)
end

local function same(c, r, g, b)
  return math.abs(c[1] - r) < 0.002 and math.abs(c[2] - g) < 0.002 and math.abs(c[3] - b) < 0.002
end

-- Corpo di carta: contorno scuro di 2 pixel con angoli tondi, smussi chiari
-- in alto e scuri in basso, grana leggera della carta.
local function cardBody(w, h, fill, grain)
  local r = Raster.new(w, h)
  r:roundRect(0, 0, w, h, 6, INK)
  r:roundRect(2, 2, w - 4, h - 4, 4, fill)
  local hi, lo, lo2 = P.mix(fill, P.white, 0.55), P.shade(fill, 0.86), P.shade(fill, 0.93)
  local function tint(x0, y0, x1, y1, c)
    r:recolor(x0, y0, x1, y1, function(cr, cg, cb, ca)
      if same(fill, cr, cg, cb) or same(lo2, cr, cg, cb) then return c[1], c[2], c[3], ca end
      return cr, cg, cb, ca
    end)
  end
  if grain then
    r:recolor(2, 2, w - 3, h - 3, function(cr, cg, cb, ca, x, y)
      if not same(fill, cr, cg, cb) then return cr, cg, cb, ca end
      local n = hash(x, y)
      if n < 0.1 then return lo2[1], lo2[2], lo2[3], ca end
      return cr, cg, cb, ca
    end)
  end
  tint(3, 2, w - 4, 2, hi); tint(2, 3, 2, h - 4, hi)
  tint(3, h - 3, w - 4, h - 3, lo); tint(w - 3, 3, w - 3, h - 4, lo)
  tint(3, h - 4, w - 4, h - 4, lo2); tint(w - 4, 3, w - 4, h - 5, lo2)
  return r
end

-- Indice d'angolo: il valore (font grande, smussato). Il seme si legge dai
-- semi centrali, così l'angolo non si confonde con il conteggio.
local function cornerIndex(card)
  local sc = P.suit[card.suit]
  local glyph = Font.body(Font.BIG, RANK_LABEL[card.rank])
  local g = Raster.new(#glyph[1], #glyph)
  g:map(glyph, {["#"] = sc.dark}, 0, 0)
  g = g:scale2x()
  return g
end

local function blitCentered(r, img, cx, cy)
  r:blit(img, cx - floor(img.w / 2), cy - floor(img.h / 2))
end

local function cardFace(card)
  local sc = P.suit[card.suit]
  local r = cardBody(CW, CH, P.cream, true)
  local idx = cornerIndex(card)
  r:blit(idx, 5, 5)
  r:blit(idx:rotated180(), CW - 5 - idx.w, CH - 5 - idx.h)

  if card.rank == 1 then
    -- alone circolare dietro l'asso
    local halo = P.mix(P.cream, sc.light, 0.35)
    r:ellipse(34, 52, 24, 24, halo)
    r:ellipse(34, 52, 22, 22, P.mix(P.cream, sc.light, 0.18))
    for i = 0, 15 do
      local a = i * math.pi / 8
      for d = 23, 26 do
        r:set(floor(34 + math.cos(a) * d), floor(52 + math.sin(a) * d), halo)
      end
    end
    blitCentered(r, suitImage(card.suit, ACE_SIZE), 34, 52)
  elseif card.rank <= 7 then
    local pip = suitImage(card.suit, PIP_SIZE)
    for _, p in ipairs(LAYOUT[card.rank]) do blitCentered(r, pip, p[1], p[2]) end
  else
    local px, py, pw, ph = 8, 22, 52, 52
    r:roundRect(px, py, pw, ph, 3, sc.dark)
    local bgA, bgB = P.mix(P.cream, sc.light, 0.5), P.mix(P.cream, sc.light, 0.32)
    r:roundRect(px + 2, py + 2, pw - 4, ph - 4, 2, bgA)
    -- raggiera dietro la figura
    r:recolor(px + 2, py + 2, px + pw - 3, py + ph - 3, function(cr, cg, cb, ca, x, y)
      local a = math.atan2(y + 0.5 - (py + 20), x + 0.5 - (px + pw / 2))
      if floor((a + math.pi) / (math.pi / 10)) % 2 == 0 then return bgB[1], bgB[2], bgB[3], ca end
      return cr, cg, cb, ca
    end)
    r:blit(figure(card):scale2x(), px + 2, py + 2)
    local icon = suitImage(card.suit, 12)
    r:blit(icon, floor((CW - 12) / 2), 6)
    r:blit(icon, floor((CW - 12) / 2), CH - 6 - 12)
  end
  return r
end

local function cardBack()
  local r = cardBody(CW, CH, P.redDark, false)
  local function lattice(inset)
    for y = inset, CH - 1 - inset do
      for x = inset, CW - 1 - inset do
        local d = (x + y) % 8 == 0 or (x - y) % 8 == 0
        if d then r:set(x, y, P.red)
        elseif (x + y) % 8 == 4 and (x - y) % 8 == 4 then r:set(x, y, P.goldDark) end
      end
    end
  end
  lattice(5)
  r:roundRect(5, 5, CW - 10, CH - 10, 4, P.gold)
  r:roundRect(7, 7, CW - 14, CH - 14, 3, P.redDark)
  r:roundRect(9, 9, CW - 18, CH - 18, 2, P.goldDark)
  r:roundRect(10, 10, CW - 20, CH - 20, 2, P.redDark)
  lattice(11)
  -- medaglione centrale
  r:ellipse(34, 52, 18, 23, INK)
  r:ellipse(34, 52, 16.5, 21.5, P.gold)
  r:ellipse(34, 52, 14.5, 19.5, P.redDark)
  r:ellipse(34, 52, 13, 18, P.mix(P.redDark, P.red, 0.5))
  local glyph = Font.body(Font.BIG, "B")
  local g = Raster.new(#glyph[1], #glyph)
  g:map(glyph, {["#"] = P.gold}, 0, 0)
  g = g:scaled(4)
  local sh = Raster.new(g.w, g.h)
  sh:blit(g, 0, 0)
  sh:recolor(0, 0, sh.w - 1, sh.h - 1, function(_, _, _, a) return P.ink[1], P.ink[2], P.ink[3], a end)
  blitCentered(r, sh, 36, 54)
  blitCentered(r, g, 34, 52)
  -- semi agli angoli
  for i, pos in ipairs({{13, 13}, {CW - 23, 13}, {13, CH - 23}, {CW - 23, CH - 23}}) do
    r:blit(suitImage(i, CORNER_SIZE), pos[1], pos[2])
  end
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
  local W, H = Sprites.JOKER_W * K, Sprites.JOKER_H * K   -- 60 x 84
  local rc = P.rarity[def.rarity] or P.rarity.comune
  local r = cardBody(W, H, rc, false)
  -- finestra del ritratto con bagliore
  local bg = P.mix(P.ink, rc, 0.3)
  r:roundRect(5, 5, 50, 50, 2, P.shade(rc, 0.55))
  r:rect(6, 6, 48, 48, bg)
  r:ellipse(30, 27, 21, 19, P.mix(bg, P.white, 0.06))
  r:ellipse(30, 27, 15, 14, P.mix(bg, P.white, 0.11))
  r:blit(face(look.face):scale2x(), 6, 6)
  -- targhetta dell'emblema
  r:roundRect(5, 56, 50, 24, 2, P.shade(rc, 0.55))
  r:rect(6, 57, 48, 22, P.mix(P.black, rc, 0.2))
  r:rect(6, 57, 48, 1, P.mix(P.black, rc, 0.35))
  local e = E[look.emblem]():scale2x()
  r:blit(e, 6 + floor((48 - e.w) / 2), 57 + floor((22 - e.h) / 2))
  if def.rarity == "raro" then
    -- stelline agli angoli
    for _, p in ipairs({{2, 2}, {W - 3, 2}, {2, H - 3}, {W - 3, H - 3}}) do
      local x, y = p[1] + (p[1] < 10 and 1 or -1), p[2] + (p[2] < 10 and 1 or -1)
      r:set(x, y, P.white); r:set(x - 1, y, P.cream); r:set(x + 1, y, P.cream)
      r:set(x, y - 1, P.cream); r:set(x, y + 1, P.cream)
    end
  end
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
  r = outlined(r):scale2x()
  if full then r:set(4, 4, P.white); r:set(5, 4, P.white); r:set(4, 5, P.white) end
  return r
end

local function coin()
  local r = Raster.new(16, 16)
  r:ellipse(8, 8, 8, 8, INK)
  r:ellipse(8, 8, 6.6, 6.6, P.goldDark)
  r:ellipse(7.6, 7.6, 5.8, 5.8, P.gold)
  r:ellipse(7.8, 7.8, 3.6, 3.6, P.goldDark)
  r:ellipse(7.6, 7.6, 2.8, 2.8, P.gold)
  r:set(5, 4, P.white); r:set(4, 5, P.white); r:set(5, 5, P.cream); r:set(6, 4, P.cream)
  return r
end

-- Lettere del logo, una immagine per lettera (per animarle una a una).
local LOGO_S = 12  -- pixel reali per pixel del font (6 pixel logici)

local function logoLetter(ch)
  local rows = Font.body(Font.BIG, ch)
  local g = Raster.new(#rows[1], #rows)
  g:map(rows, {["#"] = P.white}, 0, 0)
  local pad = 9
  local gw, gh = g.w * LOGO_S, g.h * LOGO_S
  local letter = Raster.new(gw + pad * 2, gh + pad * 2)
  for y = 0, gh - 1 do
    local t = y / (gh - 1)
    local col = t < 0.5 and P.mix(P.cream, P.gold, t * 2) or P.mix(P.gold, P.orange, (t - 0.5) * 2)
    for x = 0, gw - 1 do
      local _, _, _, a = g.data:getPixel(floor(x / LOGO_S), floor(y / LOGO_S))
      if a > 0 then letter:set(pad + x, pad + y, col) end
    end
  end
  -- rilievo: chiaro dove sopra c'è vuoto, scuro dove sotto c'è vuoto
  local body = Raster.new(letter.w, letter.h)
  body:blit(letter, 0, 0)
  letter:recolor(0, 0, letter.w - 1, letter.h - 1, function(cr, cg, cb, ca, x, y)
    if not body:opaque(x, y - 4) then return math.min(1, cr * 0.5 + 0.5), math.min(1, cg * 0.5 + 0.5), math.min(1, cb * 0.5 + 0.48), ca end
    if not body:opaque(x, y + 4) then return cr * 0.78, cg * 0.62, cb * 0.55, ca end
    return cr, cg, cb, ca
  end)
  for _ = 1, 3 do letter:outline(P.redDark, true) end
  for _ = 1, 3 do letter:outline(INK, true) end
  return letter
end

local function logoLetters()
  local list = {}
  for i = 1, #"BISCA" do list[i] = logoLetter(("BISCA"):sub(i, i)) end
  return list
end

-- Logo intero (lettere affiancate con ombra), per usi statici.
local function logo(letters)
  local gap = -6
  local w, h = 0, 0
  for i, l in ipairs(letters) do w = w + l.w + (i > 1 and gap or 0); h = math.max(h, l.h) end
  local sh = 10
  local out = Raster.new(w + sh, h + sh)
  local x = 0
  for _, l in ipairs(letters) do
    for yy = 0, l.h - 1 do
      for xx = 0, l.w - 1 do
        if l:opaque(xx, yy) then out:set(x + xx + sh, yy + sh, {0.05, 0.04, 0.08, 1}) end
      end
    end
    x = x + l.w + gap
  end
  x = 0
  for _, l in ipairs(letters) do out:blit(l, x, 0); x = x + l.w + gap end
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
  local d = {card = {}, joker = {}, bot = {}, suit = {}, suitBig = {}, logoLetters = {}}
  for id = 1, 40 do d.card[id] = cardFace(Cards.byId[id]).data end
  d.back = cardBack().data
  for _, def in ipairs(Jokers.defs) do d.joker[def.id] = jokerCard(def).data end
  for i, spec in ipairs(BOTS) do d.bot[i] = face(spec):scale2x().data end
  d.heart, d.heartEmpty, d.coin = heart(true).data, heart(false).data, coin().data
  for s = 1, 4 do
    d.suit[s] = suitImage(s, 14).data
    d.suitBig[s] = suitImage(s, 32).data
  end
  local letters = logoLetters()
  for i, l in ipairs(letters) do d.logoLetters[i] = l.data end
  d.logo = logo(letters).data
  return d
end

-- Le immagini hanno densità RES: si disegnano alla loro misura logica.
local function toImage(data)
  local img = love.graphics.newImage(data, {dpiscale = Sprites.RES})
  img:setFilter("nearest", "nearest")
  return img
end

function Sprites.build()
  local d = Sprites.buildData()
  Sprites.card, Sprites.joker, Sprites.bot, Sprites.suit, Sprites.suitBig = {}, {}, {}, {}, {}
  Sprites.logoLetters = {}
  for id, data in pairs(d.card) do Sprites.card[id] = toImage(data) end
  for id, data in pairs(d.joker) do Sprites.joker[id] = toImage(data) end
  for i, data in ipairs(d.bot) do Sprites.bot[i] = toImage(data) end
  for s = 1, 4 do Sprites.suit[s] = toImage(d.suit[s]); Sprites.suitBig[s] = toImage(d.suitBig[s]) end
  for i, data in ipairs(d.logoLetters) do Sprites.logoLetters[i] = toImage(data) end
  Sprites.back = toImage(d.back)
  Sprites.heart, Sprites.heartEmpty, Sprites.coin = toImage(d.heart), toImage(d.heartEmpty), toImage(d.coin)
  Sprites.logo = toImage(d.logo)
  return Sprites
end

return Sprites

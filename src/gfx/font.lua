-- Font pixel originali di Bisca, definiti come righe di '#' e '.'.
--
-- SMALL (h = 8): righe 1-2 accenti (attaccati alle maiuscole), righe 3-7 maiuscole (5 px),
--   righe 4-7 occhio delle minuscole (4 px), riga 8 discendenti.
-- BIG (h = 10): righe 1-2 accenti, riga 3 vuota, righe 4-10 corpo (7 px).
--   BIG è un font da titoli: le minuscole usano la forma maiuscola.
--
-- I dati sono puri; solo Font.build() usa love.image e love.graphics.

local Font = {}

Font.CHARSET = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789"
  .. "àèéìòùÀÈÉÌÒÙ +-×¤?!.,:;/%♥'\"()=<>✓✗…—"

-- Caratteri UTF-8 di una stringa, in ordine.
function Font.chars(s)
  local out = {}
  for ch in (s or Font.CHARSET):gmatch("[%z\1-\127\194-\244][\128-\191]*") do
    out[#out + 1] = ch
  end
  return out
end

local function split(def)
  local rows = {}
  for r in def:gmatch("%S+") do rows[#rows + 1] = r end
  return rows
end

local function blank(w) return string.rep(".", w) end

-- Righe del glifo con `top` righe vuote sopra, completate in basso fino ad h.
local function place(rows, top, h)
  local w = #rows[1]
  local out = {}
  for _ = 1, top do out[#out + 1] = blank(w) end
  for _, r in ipairs(rows) do out[#out + 1] = r end
  while #out < h do out[#out + 1] = blank(w) end
  return out
end

-- Due righe di accento grave o acuto, larghe w.
local function accentRows(kind, w)
  local c = math.max(0, math.floor((w - 2) / 2))
  local a, b = c, c + 1
  if kind == "acute" then a, b = c + 1, c end
  local r1, r2 = blank(w), blank(w)
  r1 = r1:sub(1, a) .. "#" .. r1:sub(a + 2)
  r2 = r2:sub(1, b) .. "#" .. r2:sub(b + 2)
  return r1, r2
end

local ACCENTED = {
  ["à"] = {"a", "grave"}, ["è"] = {"e", "grave"}, ["é"] = {"e", "acute"},
  ["ì"] = {"i", "grave"}, ["ò"] = {"o", "grave"}, ["ù"] = {"u", "grave"},
  ["À"] = {"A", "grave"}, ["È"] = {"E", "grave"}, ["É"] = {"E", "acute"},
  ["Ì"] = {"I", "grave"}, ["Ò"] = {"O", "grave"}, ["Ù"] = {"U", "grave"},
}

---------------------------------------------------------------- SMALL

local S_CAPS = {
  A = ".##. #..# #### #..# #..#",   B = "###. #..# ###. #..# ###.",
  C = ".### #... #... #... .###",   D = "###. #..# #..# #..# ###.",
  E = "#### #... ###. #... ####",   F = "#### #... ###. #... #...",
  G = ".### #... #.## #..# .###",   H = "#..# #..# #### #..# #..#",
  I = "### .#. .#. .#. ###",        J = "..## ...# ...# #..# .##.",
  K = "#..# #.#. ##.. #.#. #..#",   L = "#... #... #... #... ####",
  M = "#...# ##.## #.#.# #...# #...#",
  N = "#..# ##.# #.## #..# #..#",   O = ".##. #..# #..# #..# .##.",
  P = "###. #..# ###. #... #...",   Q = ".##. #..# #..# #.#. .#.#",
  R = "###. #..# ###. #.#. #..#",   S = ".### #... .##. ...# ###.",
  T = "### .#. .#. .#. .#.",        U = "#..# #..# #..# #..# .##.",
  V = "#...# #...# .#.#. .#.#. ..#..",
  W = "#...# #...# #.#.# ##.## #...#",
  X = "#..# #..# .##. #..# #..#",   Y = "#.# #.# .#. .#. .#.",
  Z = "#### ...# .##. #... ####",
}

-- Cifre e simboli: 5 righe (righe 3-7) o 6 righe (con discendente).
local S_SYM = {
  ["0"] = ".##. #..# #..# #..# .##.", ["1"] = ".#. ##. .#. .#. ###",
  ["2"] = "###. ...# .##. #... ####", ["3"] = "###. ...# .##. ...# ###.",
  ["4"] = "#..# #..# #### ...# ...#", ["5"] = "#### #... ###. ...# ###.",
  ["6"] = ".##. #... ###. #..# .##.", ["7"] = "#### ...# ..#. .#.. .#..",
  ["8"] = ".##. #..# .##. #..# .##.", ["9"] = ".##. #..# .### ...# .##.",
  [" "] = "... ... ... ... ...",
  ["+"] = "... .#. ### .#. ...",       ["-"] = "... ... ### ... ...",
  ["×"] = "... #.# .#. #.# ...",       ["¤"] = ".###. #.### ##### ##### .###.",
  ["?"] = "###. ...# .##. .... .#..",  ["!"] = "# # # . #",
  ["."] = ". . . . #",                 [","] = ".. .. .. .. .# #.",
  [":"] = ". # . # .",                 [";"] = ".. .# .. .# #. ..",
  ["/"] = "..# ..# .#. #.. #..",       ["%"] = "#..# ..#. .#.. #... ...#",
  ["♥"] = ".#.#. ##### ##### .###. ..#..",
  ["'"] = "# # . . .",                 ['"'] = "#.# #.# ... ... ...",
  ["("] = ".# #. #. #. .#",            [")"] = "#. .# .# .# #.",
  ["="] = "... ### ... ### ...",       ["<"] = "..# .#. #.. .#. ..#",
  [">"] = "#.. .#. ..# .#. #..",
  ["✓"] = "..... ....# ...#. #.#.. .#...",
  ["✗"] = "#...# .#.#. ..#.. .#.#. #...#",
  ["…"] = "..... ..... ..... ..... #.#.#",
  ["—"] = "..... ..... ##### ..... .....",
}

-- Minuscole: 6 righe (riga 3 ascendenti, 4-7 occhio, 8 discendenti).
local S_LOWER = {
  a = ".... .### #..# #..# .### ....",  b = "#... ###. #..# #..# ###. ....",
  c = "... .## #.. #.. .## ...",        d = "...# .### #..# #..# .### ....",
  e = ".... .##. #### #... .### ....",  f = ".## #.. ##. #.. #.. ...",
  g = ".... .### #..# .### ...# .##.",  h = "#... ###. #..# #..# #..# ....",
  k = "#.. #.# ##. #.# #.# ...",        l = "#. #. #. #. .# ..",
  m = "..... ####. #.#.# #.#.# #.#.# .....",
  n = ".... ###. #..# #..# #..# ....",  o = ".... .##. #..# #..# .##. ....",
  p = ".... ###. #..# #..# ###. #...",  q = ".... .### #..# #..# .### ...#",
  r = "... #.# ##. #.. #.. ...",        s = ".... .### ##.. ..## ###. ....",
  t = ".#. ### .#. .#. ..# ...",        u = ".... #..# #..# #..# .### ....",
  v = "... #.# #.# #.# .#. ...",        w = "..... #...# #.#.# #.#.# .#.#. .....",
  x = ".... #..# .##. .##. #..# ....",  y = ".... #..# #..# .### ...# .##.",
  z = ".... #### ..#. .#.. #### ....",
}

-- i e j hanno il puntino nella riga 2 (8 righe complete).
local S_FULL = {
  i = ". # . # # # # .",
  j = ".. .# .. .# .# .# .# #.",
  ["ì"] = "#. .# .. .# .# .# .# ..",
}

local function buildSmall()
  local h = 8
  local g = {}
  for ch, def in pairs(S_CAPS) do g[ch] = place(split(def), 2, h) end
  for ch, def in pairs(S_SYM) do g[ch] = place(split(def), 2, h) end
  for ch, def in pairs(S_LOWER) do g[ch] = place(split(def), 2, h) end
  for ch, def in pairs(S_FULL) do g[ch] = split(def) end
  for ch, info in pairs(ACCENTED) do
    if not g[ch] then
      local base, kind = info[1], info[2]
      local rows = {}
      for i, r in ipairs(g[base]) do rows[i] = r end
      rows[1], rows[2] = accentRows(kind, #rows[1])
      g[ch] = rows
    end
  end
  return {h = h, top = 2, capH = 5, glyphs = g}
end

---------------------------------------------------------------- BIG

local B_CAPS = {
  A = ".###. #...# #...# ##### #...# #...# #...#",
  B = "####. #...# #...# ####. #...# #...# ####.",
  C = ".###. #...# #.... #.... #.... #...# .###.",
  D = "####. #...# #...# #...# #...# #...# ####.",
  E = "##### #.... #.... ####. #.... #.... #####",
  F = "##### #.... #.... ####. #.... #.... #....",
  G = ".###. #...# #.... #.### #...# #...# .####",
  H = "#...# #...# #...# ##### #...# #...# #...#",
  I = "### .#. .#. .#. .#. .#. ###",
  J = "..### ...#. ...#. ...#. #..#. #..#. .##..",
  K = "#...# #..#. #.#.. ##... #.#.. #..#. #...#",
  L = "#.... #.... #.... #.... #.... #.... #####",
  M = "#...# ##.## #.#.# #.#.# #...# #...# #...#",
  N = "#...# ##..# #.#.# #..## #...# #...# #...#",
  O = ".###. #...# #...# #...# #...# #...# .###.",
  P = "####. #...# #...# ####. #.... #.... #....",
  Q = ".###. #...# #...# #...# #.#.# #..#. .##.#",
  R = "####. #...# #...# ####. #.#.. #..#. #...#",
  S = ".#### #.... #.... .###. ....# ....# ####.",
  T = "##### ..#.. ..#.. ..#.. ..#.. ..#.. ..#..",
  U = "#...# #...# #...# #...# #...# #...# .###.",
  V = "#...# #...# #...# #...# #...# .#.#. ..#..",
  W = "#...# #...# #...# #.#.# #.#.# ##.## #...#",
  X = "#...# #...# .#.#. ..#.. .#.#. #...# #...#",
  Y = "#...# #...# .#.#. ..#.. ..#.. ..#.. ..#..",
  Z = "##### ....# ...#. ..#.. .#... #.... #####",
}

local B_SYM = {
  ["0"] = ".###. #...# #..## #.#.# ##..# #...# .###.",
  ["1"] = "..#.. .##.. ..#.. ..#.. ..#.. ..#.. .###.",
  ["2"] = ".###. #...# ....# ...#. ..#.. .#... #####",
  ["3"] = "##### ...#. ..#.. ...#. ....# #...# .###.",
  ["4"] = "...#. ..##. .#.#. #..#. ##### ...#. ...#.",
  ["5"] = "##### #.... ####. ....# ....# #...# .###.",
  ["6"] = "..##. .#... #.... ####. #...# #...# .###.",
  ["7"] = "##### ....# ...#. ..#.. .#... .#... .#...",
  ["8"] = ".###. #...# #...# .###. #...# #...# .###.",
  ["9"] = ".###. #...# #...# .#### ....# ...#. .##..",
  [" "] = ".... .... .... .... .... .... ....",
  ["+"] = "..... ..#.. ..#.. ##### ..#.. ..#.. .....",
  ["-"] = ".... .... .... #### .... .... ....",
  ["×"] = "..... #...# .#.#. ..#.. .#.#. #...# .....",
  ["¤"] = "..###.. .#####. ##.#### ####### ####### .#####. ..###..",
  ["?"] = ".###. #...# ....# ...#. ..#.. ..... ..#..",
  ["!"] = "## ## ## ## ## .. ##",
  ["."] = ".. .. .. .. .. ## ##",
  [","] = ".. .. .. .. .# .# #.",
  [":"] = ".. ## ## .. ## ## ..",
  [";"] = ".. ## ## .. .# .# #.",
  ["/"] = "....# ....# ...#. ..#.. .#... #.... #....",
  ["%"] = "##..# ##..# ...#. ..#.. .#... #..## #..##",
  ["♥"] = "....... .##.##. ####### ####### .#####. ..###.. ...#...",
  ["'"] = "# # . . . . .",
  ['"'] = "#.# #.# ... ... ... ... ...",
  ["("] = "..# .#. #.. #.. #.. .#. ..#",
  [")"] = "#.. .#. ..# ..# ..# .#. #..",
  ["="] = "..... ..... ##### ..... ##### ..... .....",
  ["<"] = "...# ..#. .#.. #... .#.. ..#. ...#",
  [">"] = "#... .#.. ..#. ...# ..#. .#.. #...",
  ["✓"] = "....... ......# .....#. #...#.. .#.#... ..#.... .......",
  ["✗"] = "...... ##..## .####. ..##.. .####. ##..## ......",
  ["…"] = "..... ..... ..... ..... ..... ..... #.#.#",
  ["—"] = "...... ...... ...... ###### ...... ...... ......",
}

local function buildBig()
  local h = 10
  local g = {}
  for ch, def in pairs(B_CAPS) do
    g[ch] = place(split(def), 3, h)
    g[ch:lower()] = g[ch]
  end
  for ch, def in pairs(B_SYM) do g[ch] = place(split(def), 3, h) end
  for ch, info in pairs(ACCENTED) do
    local base, kind = info[1]:upper(), info[2]
    local rows = {}
    for i, r in ipairs(g[base]) do rows[i] = r end
    rows[1], rows[2] = accentRows(kind, #rows[1])
    g[ch] = rows
  end
  return {h = h, top = 3, capH = 7, glyphs = g}
end

Font.SMALL = buildSmall()
Font.BIG = buildBig()

function Font.missing(data)
  local out = {}
  for _, ch in ipairs(Font.chars()) do
    if not data.glyphs[ch] then out[#out + 1] = ch end
  end
  return out
end

-- Corpo del glifo (senza righe di accento/discendente): utile per disegnare
-- lettere su ImageData (indici delle carte, logo).
function Font.body(data, ch)
  local rows = data.glyphs[ch]
  local out = {}
  for r = data.top + 1, data.top + data.capH do out[#out + 1] = rows[r] end
  return out
end

-- ImageData nel formato di love.graphics.newImageFont.
function Font.imageData(data)
  local chars = Font.chars()
  local total = 1
  for _, ch in ipairs(chars) do total = total + #data.glyphs[ch][1] + 1 end
  local img = love.image.newImageData(total, data.h)
  local function sep(x)
    for y = 0, data.h - 1 do img:setPixel(x, y, 1, 0, 1, 1) end
  end
  sep(0)
  local x = 1
  for _, ch in ipairs(chars) do
    local rows = data.glyphs[ch]
    local w = #rows[1]
    for r = 1, data.h do
      for c = 1, w do
        if rows[r]:sub(c, c) == "#" then img:setPixel(x + c - 1, r - 1, 1, 1, 1, 1) end
      end
    end
    x = x + w
    sep(x)
    x = x + 1
  end
  return img, table.concat(chars)
end

-- smooth: raddoppia i glifi con scale2x (diagonali morbide) e li usa a
-- densità 2, così la misura logica del font non cambia.
function Font.make(data, smooth)
  local img, glyphs = Font.imageData(data)
  local f
  if smooth then
    local big = require("src.gfx.raster").wrap(img):scale2x().data
    f = love.graphics.newFont(love.font.newImageRasterizer(big, glyphs, 2, 2))
  else
    f = love.graphics.newImageFont(img, glyphs, 1)
  end
  f:setFilter("nearest", "nearest")
  return f
end

function Font.build()
  return {small = Font.make(Font.SMALL), big = Font.make(Font.BIG, true)}
end

return Font

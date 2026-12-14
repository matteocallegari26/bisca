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
  .. "àèéìòùÀÈÉÌÒÙ +-×¤?!.,:;/%♥'\"()=<>✓✗…—→"
  -- francese, spagnolo e tedesco
  .. "áâäçêëíîïñóôöúûüÿßÁÂÄÇÊËÍÎÏÑÓÔÖÚÛÜ¡¿±"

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

-- Accendi il pixel i (contato da 0) della riga r.
local function put(r, i) return r:sub(1, i) .. "#" .. r:sub(i + 2) end

-- Due righe di accento larghe w: grave, acuto, circonflesso, dieresi, tilde.
-- upper: la dieresi delle maiuscole del font piccolo sta nella prima riga,
-- staccata dalla lettera.
local function accentRows(kind, w, upper)
  local r1, r2 = blank(w), blank(w)
  if kind == "grave" or kind == "acute" then
    local c = math.max(0, math.floor((w - 2) / 2))
    local a, b = c, c + 1
    if kind == "acute" then a, b = c + 1, c end
    return put(r1, a), put(r2, b)
  elseif kind == "circ" then
    if w % 2 == 1 then
      local m = (w - 1) / 2
      return put(r1, m), put(put(r2, m - 1), m + 1)
    end
    local m = w / 2
    return put(put(r1, m - 1), m), put(put(r2, m - 2), m + 1)
  elseif kind == "diaer" then
    local a, b
    if w % 2 == 1 then a, b = (w - 1) / 2 - 1, (w - 1) / 2 + 1 else a, b = w / 2 - 2, w / 2 + 1 end
    local row = put(put(blank(w), math.max(0, a)), b)
    if upper then return row, r2 end
    return r1, row
  elseif kind == "tilde" then
    if w >= 5 then return ".##.#" .. blank(w - 5), "#..#." .. blank(w - 5) end
    return ".#.#", "#.#."
  end
  return r1, r2
end

local ACCENTED = {
  ["à"] = {"a", "grave"}, ["è"] = {"e", "grave"}, ["é"] = {"e", "acute"},
  ["ì"] = {"i", "grave"}, ["ò"] = {"o", "grave"}, ["ù"] = {"u", "grave"},
  ["À"] = {"A", "grave"}, ["È"] = {"E", "grave"}, ["É"] = {"E", "acute"},
  ["Ì"] = {"I", "grave"}, ["Ò"] = {"O", "grave"}, ["Ù"] = {"U", "grave"},
  ["á"] = {"a", "acute"}, ["í"] = {"i", "acute"}, ["ó"] = {"o", "acute"}, ["ú"] = {"u", "acute"},
  ["Á"] = {"A", "acute"}, ["Í"] = {"I", "acute"}, ["Ó"] = {"O", "acute"}, ["Ú"] = {"U", "acute"},
  ["â"] = {"a", "circ"}, ["ê"] = {"e", "circ"}, ["î"] = {"i", "circ"}, ["ô"] = {"o", "circ"}, ["û"] = {"u", "circ"},
  ["Â"] = {"A", "circ"}, ["Ê"] = {"E", "circ"}, ["Î"] = {"I", "circ"}, ["Ô"] = {"O", "circ"}, ["Û"] = {"U", "circ"},
  ["ä"] = {"a", "diaer"}, ["ë"] = {"e", "diaer"}, ["ï"] = {"i", "diaer"}, ["ö"] = {"o", "diaer"},
  ["ü"] = {"u", "diaer"}, ["ÿ"] = {"y", "diaer"},
  ["Ä"] = {"A", "diaer"}, ["Ë"] = {"E", "diaer"}, ["Ï"] = {"I", "diaer"}, ["Ö"] = {"O", "diaer"}, ["Ü"] = {"U", "diaer"},
  ["ñ"] = {"n", "tilde"}, ["Ñ"] = {"N", "tilde"},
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
  ["×"] = "... #.# .#. #.# ...",       ["¤"] = ".###.. #...#. #.#.#. #...#. .###..",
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
  ["→"] = "..#.. ...#. ##### ...#. ..#..",
  ["¡"] = "# . # # #",                 ["¿"] = "..#. .... .##. #... .###",
  ["±"] = ".#. ### .#. ... ###",
  ["Ç"] = ".### #... #... #... .### .#..",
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
  ["ç"] = "... .## #.. #.. .## .#.",
  ["ß"] = ".##. #..# #.#. #..# #.## #...",
}

-- i e j hanno il puntino nella riga 2 (8 righe complete).
local S_FULL = {
  i = ". # . # # # # .",
  j = ".. .# .. .# .# .# .# #.",
  ["ì"] = "#. .# .. .# .# .# .# ..",
  ["í"] = ".# #. .. #. #. #. #. ..",
  ["î"] = ".#. #.# ... .#. .#. .#. .#. ...",
  ["ï"] = "... #.# ... .#. .#. .#. .#. ...",
}

-- Segni troppo fitti per la griglia: in alta definizione si disegnano a tratti
-- (centri delle celle, righe contate da 0), con penna r più sottile.
local S_STROKES = {
  e = {r = 0.46, 0, 4.55, 3, 4.55,  3, 4.55, 3, 3.9,  3, 3.9, 2.2, 2.95,  2.2, 2.95, 0.8, 2.95,
       0.8, 2.95, 0, 3.8,  0, 3.8, 0, 5.2,  0, 5.2, 0.8, 6.05,  0.8, 6.05, 2.9, 6.05},
  s = {r = 0.46, 2.9, 2.95, 0.8, 2.95,  0.8, 2.95, 0, 3.7,  0, 3.7, 0.8, 4.5,  0.8, 4.5, 2.2, 4.5,
       2.2, 4.5, 3, 5.3,  3, 5.3, 2.2, 6.05,  2.2, 6.05, 0.1, 6.05},
  ["¤"] = {r = 0.40, 1.2, 2.1, 2.8, 2.1,  2.8, 2.1, 3.9, 3.2,  3.9, 3.2, 3.9, 4.8,  3.9, 4.8, 2.8, 5.9,
       2.8, 5.9, 1.2, 5.9,  1.2, 5.9, 0.1, 4.8,  0.1, 4.8, 0.1, 3.2,  0.1, 3.2, 1.2, 2.1,  2, 3.6, 2, 4.4},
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
      rows[1], rows[2] = accentRows(kind, #rows[1], base:match("%u") ~= nil)
      g[ch] = rows
    end
  end
  local strokes = {}
  for ch, st in pairs(S_STROKES) do strokes[ch] = st end
  for ch, info in pairs(ACCENTED) do strokes[ch] = S_STROKES[info[1] ] end
  return {h = h, top = 2, capH = 5, glyphs = g, strokes = strokes}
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
  ["¤"] = "..###.... .#...#... #..#..#.. #..#..#.. #..#..#.. .#...#... ..###....",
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
  ["→"] = "...#... ....#.. .....#. ####### .....#. ....#.. ...#...",
  ["¡"] = "## .. ## ## ## ## ##",
  ["¿"] = "..#.. ..... ..#.. .#... #.... #...# .###.",
  ["±"] = "..#.. ..#.. ##### ..#.. ..#.. ..... #####",
  ["Ç"] = ".###. #...# #.... #.... #...# .###. ..#..",
  ["ß"] = ".###. #...# #..#. #.##. #...# #...# #.##.",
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
  -- le minuscole speciali usano la stessa forma delle maiuscole
  g["ç"] = g["Ç"]
  return {h = h, top = 3, capH = 7, glyphs = g, weight = 0.80}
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

-- Larghezza in pixel di s scritto con il font (1 px tra le lettere, come
-- newImageFont): permette di misurare i testi anche senza grafica.
function Font.width(data, s)
  local w, n = 0, 0
  for _, ch in ipairs(Font.chars(s)) do
    local g = data.glyphs[ch]
    if g then w = w + #g[1]; n = n + 1 end
  end
  return n > 0 and w + n - 1 or 0
end

-- Corpo del glifo (senza righe di accento/discendente): utile per disegnare
-- lettere su ImageData (indici delle carte, logo).
function Font.body(data, ch)
  local rows = data.glyphs[ch]
  local out = {}
  for r = data.top + 1, data.top + data.capH do out[#out + 1] = rows[r] end
  return out
end

---------------------------------------------------------------- alta definizione

local HD = 4   -- pixel reali per pixel del font

-- Un segno ridisegnato a k pixel per cella: le celle accese diventano tratti
-- continui con le estremità arrotondate, e quelle in diagonale si uniscono
-- con una linea obliqua invece di una scaletta.
function Font.hdGlyph(data, ch, k)
  local rows = data.glyphs[ch]
  local w, h = #rows[1], #rows
  local img = love.image.newImageData(w * k, h * k)
  local function on(x, y) return x >= 0 and y >= 0 and x < w and y < h and rows[y + 1]:byte(x + 1) == 35 end
  local segs = {}
  -- un segno a tratti prende dalla griglia solo l'accento
  local strokes = data.strokes and data.strokes[ch]
  for y = 0, (strokes and data.top or h) - 1 do
    for x = 0, w - 1 do
      if on(x, y) then
        local e, s = on(x + 1, y), on(x, y + 1)
        segs[#segs + 1] = {x, y, x, y}
        if e then segs[#segs + 1] = {x, y, x + 1, y} end
        if s then segs[#segs + 1] = {x, y, x, y + 1} end
        if on(x + 1, y + 1) and not e and not s then segs[#segs + 1] = {x, y, x + 1, y + 1} end
        if on(x - 1, y + 1) and not on(x - 1, y) and not s then segs[#segs + 1] = {x, y, x - 1, y + 1} end
        -- blocco 2x2 pieno: si riempie anche il centro
        if e and s and on(x + 1, y + 1) then segs[#segs + 1] = {x, y + 0.5, x + 1, y + 0.5} end
      end
    end
  end
  -- i tratti spessi rientrano dai bordi, così il segno tiene la sua misura
  local e = math.max(0, (data.weight or 0.56) - 0.56)
  local sx, sy = w > 1 and (w - 1 - 2 * e) / (w - 1) or 1, h > 1 and (h - 1 - 2 * e) / (h - 1) or 1
  local ox, oy = w > 1 and e or 0, h > 1 and e or 0
  for _, g in ipairs(segs) do
    g[1], g[3] = ox + g[1] * sx, ox + g[3] * sx
    g[2], g[4] = oy + g[2] * sy, oy + g[4] * sy
  end
  local R = data.weight or 0.56
  for _, g in ipairs(segs) do g[5] = R end
  for i = 1, strokes and #strokes or 0, 4 do
    segs[#segs + 1] = {strokes[i], strokes[i + 1], strokes[i + 2], strokes[i + 3], strokes.r}
  end
  -- estremità un po' squadrate: distanza con esponente 3 invece del cerchio
  for py = 0, h * k - 1 do
    for px = 0, w * k - 1 do
      local x, y = (px + 0.5) / k - 0.5, (py + 0.5) / k - 0.5
      for i = 1, #segs do
        local g = segs[i]
        local dx, dy = g[3] - g[1], g[4] - g[2]
        local l2 = dx * dx + dy * dy
        local t = l2 > 0 and math.max(0, math.min(1, ((x - g[1]) * dx + (y - g[2]) * dy) / l2)) or 0
        local ex, ey = math.abs(x - g[1] - dx * t), math.abs(y - g[2] - dy * t)
        local inside
        local R = g[5]
        if dx ~= 0 and dy ~= 0 then inside = ex * ex + ey * ey <= R * R
        else inside = ex * ex * ex + ey * ey * ey <= R * R * R end
        if inside then img:setPixel(px, py, 1, 1, 1, 1); break end
      end
    end
  end
  return img
end

-- Font ad alta definizione: stesse misure logiche, HD volte più definito.
function Font.make(data)
  local chars = Font.chars()
  local total = 1
  for _, ch in ipairs(chars) do total = total + #data.glyphs[ch][1] * HD + 1 end
  local img = love.image.newImageData(total, data.h * HD)
  local x = 0
  local function sep()
    for y = 0, data.h * HD - 1 do img:setPixel(x, y, 1, 0, 1, 1) end
    x = x + 1
  end
  sep()
  for _, ch in ipairs(chars) do
    local g = Font.hdGlyph(data, ch, HD)
    img:paste(g, x, 0, 0, 0, g:getWidth(), g:getHeight())
    x = x + g:getWidth()
    sep()
  end
  local f = love.graphics.newFont(love.font.newImageRasterizer(img, table.concat(chars), HD, HD))
  f:setFilter("linear", "linear")
  return f
end

function Font.build()
  return {small = Font.make(Font.SMALL), big = Font.make(Font.BIG)}
end

return Font

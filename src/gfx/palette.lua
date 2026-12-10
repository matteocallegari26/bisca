-- Palette originale di Bisca (colori 0..1).
local function hex(h)
  local r = tonumber(h:sub(1, 2), 16) / 255
  local g = tonumber(h:sub(3, 4), 16) / 255
  local b = tonumber(h:sub(5, 6), 16) / 255
  return {r, g, b, 1}
end

local P = {
  black      = hex("0d0b14"),
  ink        = hex("1b1726"),
  panel      = hex("2a2438"),
  panelLight = hex("3d3552"),
  panelEdge  = hex("564a73"),
  shadow     = {0, 0, 0, 0.45},
  white      = hex("f4efe2"),
  cream      = hex("efe3c8"),
  creamDark  = hex("d3c19c"),
  text       = hex("f4efe2"),
  textDim    = hex("a79fbd"),
  gold       = hex("f2b33d"),
  goldDark   = hex("b8761f"),
  red        = hex("e04848"),
  redDark    = hex("9c2a3a"),
  blue       = hex("3d8fe0"),
  blueDark   = hex("235a9e"),
  cyan       = hex("5fd3e8"),
  green      = hex("4fb35a"),
  greenDark  = hex("2d6e3b"),
  brown      = hex("8a5a32"),
  brownDark  = hex("5a3820"),
  orange     = hex("ee7d2f"),
  purple     = hex("8a4fd1"),
  pink       = hex("e86fa6"),
  skin       = hex("f0c39a"),
  skinDark   = hex("c98d64"),
  chips      = hex("3d8fe0"),   -- fiches
  mult       = hex("e04848"),   -- molt
}

-- Colori dei semi (spec 13): Bastoni verde/marrone, Spade azzurro, Coppe rosso, Denari oro.
P.suit = {
  {main = P.green, dark = P.brownDark, light = hex("8fd88a")},
  {main = P.blue,  dark = P.blueDark,  light = hex("9cd2ff")},
  {main = P.red,   dark = P.redDark,   light = hex("ff9a8a")},
  {main = P.gold,  dark = P.goldDark,  light = hex("ffe08a")},
}

P.rarity = {
  comune    = hex("6d7fa8"),
  noncomune = hex("4fb35a"),
  raro      = hex("f2b33d"),
}

-- Sfondo per stato del gioco: fondo, campo, vena, filo, e la forma della
-- marmorizzatura (scala, turbolenza, pettine, velocità; vedi Shaders.SWIRL).
-- Ogni boss ha il suo tavolo ("boss_" .. id).
local function theme(a, b, c, d, scale, warp, comb)
  return {hex(a), hex(b), hex(c), hex(d), shape = {scale, warp, comb, 0.05}}
end

P.themes = {
  normal = theme("0d2f2c", "17554a", "257a63", "d9b25a", 1.0, 1.0, 0.0),
  shop   = theme("0e1b3d", "1a3674", "2f5fae", "e0b860", 1.5, 0.35, 1.15),
  title  = theme("180d30", "35195f", "1d5f58", "e2a94a", 0.9, 1.35, 0.0),
  boss   = theme("230a26", "571536", "8e2b40", "f0a03c", 1.3, 1.7, 0.0),
  boss_rovescio  = theme("1c0b33", "43187a", "7a35b8", "5fd3e8", 1.1, 1.6, -1.2),
  boss_notaio    = theme("1d1714", "43352a", "6e5a45", "e6d3a0", 1.9, 0.25, 0.5),
  boss_nebbia    = theme("1b232e", "364656", "5d7386", "c8d8e0", 0.6, 2.2, 0.0),
  boss_buio      = theme("08070d", "16131f", "2b2440", "8a4fd1", 1.0, 1.4, 0.0),
  boss_ladro     = theme("0e1a12", "24401f", "4d6b2a", "e8c14a", 1.6, 1.3, 0.7),
  boss_tiranno   = theme("2b0710", "6d1020", "a82a2c", "f2b33d", 1.4, 0.5, 1.5),
  boss_strozzino = theme("25130a", "5a2f12", "94551c", "ffd35a", 1.2, 1.1, 1.0),
  boss_fretta    = theme("2e0f08", "7a2410", "c74d1c", "ffd98a", 1.8, 1.9, 0.0),
}

-- Colori extra per ritratti e oggetti.
P.hairBrown  = hex("6b4226")
P.hairBlack  = hex("2b2233")
P.hairGray   = hex("b9b4c4")
P.hairBlonde = hex("e8c46a")
P.hairRed    = hex("c4562e")
P.skinTan    = hex("c98d64")
P.skinTanDark = hex("9a6444")
P.navy       = hex("24305e")
P.teal       = hex("2f9a8f")
P.tan        = hex("c79a5b")
P.pinkLight  = hex("f5a8c8")
P.glass      = hex("bfefff")

-- Mescola due colori (t = 0 → a, t = 1 → b).
function P.mix(a, b, t)
  return {a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t, 1}
end

-- Scurisce (f < 1) o schiarisce verso il bianco (f > 1).
function P.shade(c, f)
  if f <= 1 then return {c[1] * f, c[2] * f, c[3] * f, 1} end
  return P.mix(c, {1, 1, 1, 1}, f - 1)
end

P.hex = hex
return P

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

-- Tre colori per lo sfondo a vortice, per stato del gioco.
P.themes = {
  normal = {hex("0f3a36"), hex("1d6b5a"), hex("2f9a7c")},
  boss   = {hex("2a0d2e"), hex("6b1a3e"), hex("a8324a")},
  shop   = {hex("0f1f45"), hex("1f3f8a"), hex("3a6fc4")},
  title  = {hex("1a1033"), hex("3b2170"), hex("1d6b5a")},
}

P.hex = hex
return P

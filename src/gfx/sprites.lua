-- Immagini del gioco, tutte disegnate dal codice all'avvio: carte, jolly,
-- ritratti, cuori, monete, semi e logo. buildData() lavora solo su ImageData
-- (si può provare senza finestra); build() le trasforma in immagini.
local P = require("src.gfx.palette")
local Cards = require("src.core.cards")
local Jokers = require("src.core.jokers")
local Font = require("src.gfx.font")
local Ink = require("src.gfx.ink")
local Suits = require("src.gfx.suits")
local CardsArt = require("src.gfx.cards_art")
local JokersArt = require("src.gfx.jokers_art")
local Frames = require("src.gfx.frames")
local Emblems = require("src.gfx.emblems")
local GithubArt = require("src.gfx.github_art")

-- Misure logiche degli sprite. I dati hanno RES pixel reali per pixel logico.
local Sprites = {CARD_W = 34, CARD_H = 52, JOKER_W = 30, JOKER_H = 42, BOT_SIZE = 24, RES = 4}

local K = Sprites.RES
local INK = P.ink
local floor = math.floor

---------------------------------------------------------------- piccole icone

local HEART = {4.5, 7.3, 1.5, 4.6, 0.6, 2.6, 1.3, 1.0, 3.0, 0.7, 4.5, 1.9, 6.0, 0.7, 7.7, 1.0, 8.4, 2.6, 7.5, 4.6}

local function heart(full)
  local c = Ink.new(9, 8, K)
  local m = c:mask():blob(HEART)
  if full then
    c:fill(m, P.red, {ol = 0.5, sh = 0.9, deep = 0.4, hl = 0.4})
    c:stroke({1.9, 2.9, 2.2, 1.9, 3.0, 1.6}, 0.5, P.white)
    c:paint(c:mask():ell(1.95, 3.7, 0.28), P.white)
  else
    c:fill(m, P.hex("4d465f"), {ol = 0.5, sh = 0.7, hl = 0.35})
  end
  return c.data
end

-- Cuore della vita del matto: a spicchi viola e oro, come un costume da giullare.
local function heartFool()
  local c = Ink.new(9, 8, K)
  local m = c:mask():blob(HEART)
  c:fill(m, P.purple, {ol = 0.5, sh = 0.9, deep = 0.4, hl = 0.4})
  for _, r in ipairs({{4.5, 0, 4.5, 3.7}, {0, 3.7, 4.5, 4.3}}) do
    c:fill(c:mask():rect(r[1], r[2], r[3], r[4]), P.gold, {ol = 0, clip = m, sh = 0.5, hl = 0.3})
  end
  c:stroke({1.9, 2.9, 2.2, 1.9, 3.0, 1.6}, 0.5, P.white)
  return c.data
end

-- Il berretto del matto, per il cartello.
local function matto()
  local c = Ink.new(24, 24, 8)
  Emblems.matto(c)
  return c.data
end

local function coin()
  local c = Ink.new(8, 8, K)
  c:fill(c:mask():ell(4, 4, 3.45), P.gold, {ol = 0.5, sh = 0.7, hl = 0.4})
  local ring = c:mask():ell(4, 4, 2.6); ring:cut():ell(4, 4, 2.25)
  c:paint(ring, P.goldDark)
  -- un bicchiere inciso
  c:paint(c:mask():poly({2.9, 2.5, 5.1, 2.5, 4.8, 4.1, 4.25, 4.5, 4.25, 5.1, 4.9, 5.5, 3.1, 5.5, 3.75, 5.1, 3.75, 4.5, 3.2, 4.1}), P.goldDark)
  c:stroke({1.5, 3.4, 2.1, 2.1, 3.1, 1.5}, 0.4, P.white)
  return c.data
end

---------------------------------------------------------------- logo

local LOGO_CELL = 24   -- pixel reali per cella del carattere (6 logici)
local LOGO_PAD = 18

-- Una lettera dorata del logo: smalto a fasce, bordo rosso e bordo scuro.
local function logoLetter(ch)
  local g = Font.hdGlyph(Font.BIG, ch, LOGO_CELL)
  local top, gw = Font.BIG.top * LOGO_CELL, g:getWidth()
  local gh = Font.BIG.capH * LOGO_CELL
  local c = Ink.new(gw + LOGO_PAD * 2, gh + LOGO_PAD * 2, 1)
  local m = c:mask()
  for y = 0, gh - 1 do
    for x = 0, gw - 1 do
      if select(4, g:getPixel(x, y + top)) > 0 then m.m[(y + LOGO_PAD) * c.w + x + LOGO_PAD] = 1 end
    end
  end
  m:touch(LOGO_PAD, LOGO_PAD, LOGO_PAD + gw - 1, LOGO_PAD + gh - 1)
  c:fill(m, P.redDark, {ol = 14, line = INK, flat = true})
  c:fill(m, P.redDark, {ol = 9.5, line = P.hex("b02f3c"), flat = true})
  local face = {base = P.gold, dark = P.hex("d2832a"), deep = P.hex("a0561f"), lite = P.hex("fff0b8"), hi = P.white, line = P.hex("5c1826")}
  local y0, span = LOGO_PAD, gh
  c:fill(m, face, {ol = 2.5, sh = 6, deep = 2.6, hl = 4, tex = function(x, y, tone)
    if tone ~= "base" then return tone end
    local t = (y - y0) / span
    -- crema in alto, oro, arancio in basso; passaggi a retino
    local d = ((floor(x / 2) + floor(y / 2)) % 2 == 0) and 0.03 or -0.03
    t = t + d
    if t < 0.20 then return P.hex("ffe9a6") elseif t < 0.46 then return P.hex("ffcf5c") elseif t < 0.72 then return P.gold end
    return P.hex("ee9a35")
  end})
  return c.data
end

---------------------------------------------------------------- costruzione

-- Elenco delle immagini da costruire: {gruppo, chiave, funzione}. Le prime
-- sono quelle del logo, che la schermata di caricamento mostra subito.
function Sprites.steps()
  local list = {}
  local function add(group, key, fn) list[#list + 1] = {group = group, key = key, fn = fn} end
  for i = 1, #"BISCA" do add("logoLetters", i, function() return logoLetter(("BISCA"):sub(i, i)) end) end
  add(nil, "heart", function() return heart(true) end)
  add(nil, "heartEmpty", function() return heart(false) end)
  add(nil, "heartFool", heartFool)
  add(nil, "matto", matto)
  add(nil, "coin", coin)
  add(nil, "github", GithubArt.icon)
  for s = 1, 4 do
    add("suit", s, function() return Suits.image(s, 28) end)
    add("suitBig", s, function() return Suits.image(s, 64) end)
  end
  for _, name in ipairs({"wood", "red", "gold"}) do add("frame", name, function() return Frames.data(name) end) end
  add(nil, "back", CardsArt.back)
  for id = 1, 40 do add("card", id, function() return CardsArt.face(Cards.byId[id]) end) end
  for _, def in ipairs(Jokers.defs) do add("joker", def.id, function() return JokersArt.joker(def) end) end
  for i = 1, #JokersArt.BOTS do add("bot", i, function() return JokersArt.bot(i) end) end
  return list
end

-- Esegue i passi e mette ogni risultato (passato per conv) in out.
local function run(out, conv, progress)
  local list = Sprites.steps()
  for i, s in ipairs(list) do
    local v = conv(s.fn())
    if s.group then
      out[s.group] = out[s.group] or {}
      out[s.group][s.key] = v
    else
      out[s.key] = v
    end
    if progress then progress(i, #list) end
  end
  return out
end

function Sprites.buildData()
  return run({}, function(data) return data end)
end

-- Le immagini hanno densità RES: si disegnano alla loro misura logica.
local function toImage(data)
  local img = love.graphics.newImage(data, {dpiscale = K, mipmaps = true})
  img:setFilter("linear", "linear")
  img:setMipmapFilter("linear")
  return img
end

-- Costruisce tutto; progress(i, n), se c'è, è chiamata dopo ogni immagine.
function Sprites.build(progress)
  return run(Sprites, toImage, progress)
end

return Sprites

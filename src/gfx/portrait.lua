-- Ritratti a mezzo busto in alta definizione (bot, jolly, teste delle figure).
-- Ogni personaggio è una scheda di tratti; si disegna in un quadrato di
-- 48x48 unità sulla tela Ink già posizionata con at().
local P = require("src.gfx.palette")
local Ink = require("src.gfx.ink")

local Portrait = {SIZE = 48}

local INK = P.ink
local CX = 24

-- Contorno della testa per ogni forma del viso, e mezza larghezza agli occhi.
local JAWS = {
  round  = {w = 10, pts = {24, 8.5, 31, 10.5, 34, 17, 34, 24, 32, 30, 28, 34.4, 24, 35.6, 20, 34.4, 16, 30, 14, 24, 14, 17, 17, 10.5}},
  square = {w = 10.4, pts = {24, 8.5, 31, 10, 34.4, 16, 34.4, 25, 33.6, 31.5, 29.5, 35.4, 24, 36.4, 18.5, 35.4, 14.4, 31.5, 13.6, 25, 13.6, 16, 17, 10}},
  long   = {w = 8.8, pts = {24, 7.5, 30, 9.5, 32.8, 16, 32.8, 24, 31, 31, 27.6, 36, 24, 37.6, 20.4, 36, 17, 31, 15.2, 24, 15.2, 16, 18, 9.5}},
  wide   = {w = 11.8, pts = {24, 9.5, 32, 11.5, 35.8, 18, 36, 25, 34.2, 31.4, 29.4, 35.4, 24, 36.2, 18.6, 35.4, 13.8, 31.4, 12, 25, 12.2, 18, 16, 11.5}},
  thin   = {w = 9, pts = {24, 8.5, 30, 10.5, 33, 17, 32.6, 24, 30, 30.5, 26.4, 35.2, 24, 36, 21.6, 35.2, 18, 30.5, 15.4, 24, 15, 17, 18, 10.5}},
}

local function mixc(a, b, t) return P.mix(a, b, t) end

-- Toni della pelle: ombre rosate invece che violacee.
local function skinTones(c)
  if c.base then return c end
  return {
    base = c,
    dark = mixc(c, {0.66, 0.27, 0.24}, 0.34),
    deep = mixc(c, {0.38, 0.12, 0.22}, 0.58),
    lite = mixc(c, {1, 0.95, 0.82}, 0.34),
    hi   = mixc(c, {1, 0.97, 0.88}, 0.66),
    line = mixc(mixc(c, {0.38, 0.12, 0.22}, 0.7), INK, 0.72),
  }
end

---------------------------------------------------------------- materiali

-- Ciocche: righe ondulate più scure e più chiare dentro una massa di capelli.
local function strands(freq, slant)
  freq, slant = freq or 1, slant or 0.25
  return function(x, y, tone)
    local v = math.sin((x + y * slant + math.sin(y * 0.5) * 0.7) * 2.4 * freq)
    if v > 0.82 then return tone == "base" and "dark" or (tone == "lite" and "base" or tone) end
    if v < -0.9 and tone == "base" then return "lite" end
    return tone
  end
end

local function curls(x, y, tone)
  local a = math.sin(x * 1.9 + math.cos(y * 1.3) * 1.4) * math.cos(y * 1.9 + math.sin(x * 1.1))
  if a > 0.62 then return "lite" elseif a < -0.60 then return "dark" end
  return tone
end

local function plaid(c2)
  return function(x, y, tone)
    local a, b = math.floor(x / 2.6) % 2 == 0, math.floor(y / 2.6) % 2 == 0
    if a and b then return tone == "base" and "deep" or tone end
    if a or b then return tone == "base" and "dark" or tone end
    if c2 and math.floor(x * 2) % 10 == 0 then return c2 end
    return tone
  end
end

local function stripes(c2, horizontal, step)
  step = step or 3
  return function(x, y, tone)
    local v = horizontal and y or x
    if math.floor(v / step * 2) % 2 == 0 then
      if tone == "dark" or tone == "deep" then return mixc(c2, P.ink, 0.35) end
      return c2
    end
    return tone
  end
end

local function dots(c2, step)
  step = step or 4
  return function(x, y, tone)
    local row = math.floor(y / step)
    local fx = ((x + (row % 2) * step / 2) % step) - step / 2
    local fy = (y % step) - step / 2
    if fx * fx + fy * fy < step * step * 0.055 then
      return tone == "dark" and mixc(c2, P.ink, 0.3) or c2
    end
    return tone
  end
end

---------------------------------------------------------------- busto

local function torso(c, o)
  local shirt = o.shirt or P.blue
  local bw = (o.build or 1)
  local L, R = 24 - 21 * bw, 24 + 21 * bw
  local m = c:mask():blob({L, 58, L + 0.4, 47, L + 3.5, 42.2, 15, 38.6, 20, 37, 24, 37.6, 28, 37, 33, 38.6, R - 3.5, 42.2, R - 0.4, 47, R, 58})
  local tex = o.plaid and plaid(o.plaid ~= true and o.plaid) or (o.stripes and stripes(o.stripes == true and P.white or o.stripes, true, 3.4))
    or (o.dots and dots(o.dots, 4)) or nil
  c:fill(m, shirt, {ol = 0.9, sh = 2.6, hl = 1, tex = tex})
  -- pieghe
  if not tex then
    local d = Ink.tones(shirt).dark
    c:stroke({L + 7, 47.8, L + 8.4, 44.6}, 0.7, d, {clip = m}); c:stroke({R - 7, 47.8, R - 8.4, 44.6}, 0.7, d, {clip = m})
  end
  if o.half then
    local h = c:mask():rect(24, 30, 24, 20)
    c:fill(m, o.half, {ol = 0, sh = 2.6, hl = 0.8, clip = h})
    c:stroke({24, 37, 24, 48}, 0.9, INK, {clip = m, straight = true})
  end
  return m
end

local function neck(c, skin)
  local m = c:mask():poly({19.6, 30, 28.4, 30, 28.6, 37.4, 26, 40.6, 24, 41.4, 22, 40.6, 19.4, 37.4})
  c:fill(m, skinTones(skin), {ol = 0.7, sh = 0, hl = 0})
  c:paint(c:mask():poly({19.6, 33, 28.4, 33, 28.5, 37, 25, 38.4, 21, 37.6, 19.5, 36}), skinTones(skin).dark, m)
end

local function clothes(c, o, body)
  local shirt = o.shirt or P.blue
  if o.vest then
    for _, s in ipairs({-1, 1}) do
      local m = c:mask():poly({24 + s * 3.2, 48, 24 + s * 5.2, 43, 24 + s * 8.6, 37.8, 24 + s * 15.5, 39.2, 24 + s * 17.5, 48})
      c:fill(m, o.vest, {ol = 0.7, sh = 1.4, hl = 0.8, clip = body})
    end
    c:paint(c:mask():ell(24, 43.4, 0.7):ell(24, 46.8, 0.7), INK)
  end
  if o.jacket then
    for _, s in ipairs({-1, 1}) do
      local m = c:mask():poly({24 + s * 2, 52, 24 + s * 4.4, 45.5, 24 + s * 6.2, 37.2, 24 + s * 12, 38, 24 + s * 22, 43, 24 + s * 22.5, 52})
      c:fill(m, o.jacket, {ol = 0.8, sh = 1.8, hl = 0.9, clip = body, tex = o.pin and stripes(mixc(o.jacket, P.white, 0.22), false, 2.6) or nil})
      -- rever
      local l = c:mask():poly({24 + s * 3.4, 48, 24 + s * 6, 37.4, 24 + s * 9.6, 38.6, 24 + s * 11.4, 42, 24 + s * 8.8, 42.6, 24 + s * 9.6, 44.4})
      c:fill(l, mixc(o.jacket, P.white, 0.08), {ol = 0.7, sh = 1, hl = 0.8, clip = body})
    end
  end
  if o.fur then
    local m = c:mask():blob({12, 41, 16, 37.2, 21, 37.4, 24, 41.4, 27, 37.4, 32, 37.2, 36, 41, 33.4, 43.6, 27.6, 44.2, 24, 47, 20.4, 44.2, 14.6, 43.6})
    c:fill(m, P.white, {ol = 0.9, sh = 1.6, hl = 0.6, tex = function(x, y, tone)
      local gx, gy = (x + math.floor(y / 3) * 1.6) % 3.4, y % 3
      if gx < 0.9 and gy > 0.8 and gy < 2.2 then return INK end
      return tone
    end})
  end
  if o.collar then
    for _, s in ipairs({-1, 1}) do
      c:fill(c:mask():poly({24, 40.8, 24 + s * 4.6, 35.8, 24 + s * 7.4, 38.4, 24 + s * 5.2, 43}), o.collar == true and P.white or o.collar, {ol = 0.7, sh = 0.9, hl = 0.6})
    end
  end
  if o.tie then
    c:fill(c:mask():poly({22.6, 40.6, 25.4, 40.6, 25, 43, 26.8, 50, 21.2, 50, 23, 43}), o.tie, {ol = 0.7, sh = 0.9, hl = 0.6, tex = function(x, y, tone)
      if (x + y) % 3 < 0.8 and y > 43 then return "lite" end
      return tone
    end})
    c:fill(c:mask():poly({22, 39.6, 26, 39.6, 25.2, 42.6, 22.8, 42.6}), o.tie, {ol = 0.7, sh = 0.8, hl = 0.5})
  end
  if o.bowtie then
    for _, s in ipairs({-1, 1}) do
      c:fill(c:mask():blob({24, 41.2, 24 + s * 4.4, 38.6, 24 + s * 5.4, 41.4, 24 + s * 4.4, 44.2}), o.bowtie, {ol = 0.8, sh = 1, hl = 0.7})
    end
    c:fill(c:mask():ell(24, 41.3, 1.3, 1.6), o.bowtie, {ol = 0.7, sh = 0.6, hl = 0.4})
  end
  if o.scarf then
    c:fill(c:mask():blob({15.4, 37.4, 19, 35.2, 24, 37.4, 29, 35.2, 32.6, 37.4, 31.6, 41, 24, 42.8, 16.4, 41}), o.scarf, {ol = 0.9, sh = 1.4, hl = 0.8, tex = strands(0.6, 1.4)})
    c:fill(c:mask():poly({28, 40.4, 32, 39.6, 34, 51, 29, 51}), o.scarf, {ol = 0.9, sh = 1.2, hl = 0.8})
  end
  if o.apron then
    c:fill(c:mask():poly({16, 43, 32, 43, 33.6, 52, 14.4, 52}), P.white, {ol = 0.8, sh = 1.2, hl = 0.8})
    c:stroke({16.6, 43.2, 17.4, 37.6}, 1.4, P.white); c:stroke({31.4, 43.2, 30.6, 37.6}, 1.4, P.white)
    c:stroke({20, 46.4, 28, 46.4}, 0.6, P.creamDark, {straight = true})
  end
  if o.highcollar then
    for _, s in ipairs({-1, 1}) do
      c:fill(c:mask():poly({24 + s * 3, 43, 24 + s * 8.6, 29.6, 24 + s * 13.4, 31.4, 24 + s * 12.4, 41, 24 + s * 7, 46}), o.highcollar == true and P.brown or o.highcollar, {ol = 0.9, sh = 1.4, hl = 1})
    end
  end
  if o.chain then
    local pts = {14.8, 38.6, 18, 43.2, 24, 45.4, 30, 43.2, 33.2, 38.6}
    local l = Ink.smooth(pts, false, 10)
    for i = 1, #l - 1, 4 do c:fill(c:mask():ell(l[i], l[i + 1], 0.95), P.gold, {ol = 0.6, sh = 0.5, hl = 0.5}) end
    c:fill(c:mask():ell(24, 46.4, 2.1), P.gold, {ol = 0.7, sh = 0.8, hl = 0.7})
  end
  if o.pearls then
    local l = Ink.smooth({17, 37.8, 20, 41.4, 24, 42.8, 28, 41.4, 31, 37.8}, false, 6)
    for i = 1, #l - 1, 4 do c:fill(c:mask():ell(l[i], l[i + 1], 1), P.white, {ol = 0.6, sh = 0.5, hl = 0.4}) end
  end
  if o.buttons then
    for i = 0, 1 do c:fill(c:mask():ell(24, 43 + i * 4, 0.9), o.buttons, {ol = 0.6, sh = 0.5, hl = 0.3}) end
  end
end

---------------------------------------------------------------- viso

local function eyes(c, o, w, skin)
  local kind = o.eyes or "normal"
  local tS = skinTones(skin)
  local iris = o.iris or P.hairBrown
  local d = 4.7 * w / 10
  for _, s in ipairs({-1, 1}) do
    local x, y = CX + s * d, 21.4
    if kind == "small" then
      c:paint(c:mask():ell(x, y, 1.1, 1.3), INK); c:paint(c:mask():ell(x - 0.4, y - 0.5, 0.4), P.white)
    elseif kind == "squint" then
      c:stroke({x - 2.4, y + 0.6, x, y - 0.7, x + 2.4, y + 0.6}, 1.1, INK)
      c:stroke({x - 1.8, y + 2.2, x, y + 2.8, x + 1.8, y + 2.2}, 0.5, tS.dark)
    elseif kind == "closed" then
      c:stroke({x - 2.4, y, x, y + 1.3, x + 2.4, y}, 1.1, INK)
    else
      local ry = kind == "wide" and 2.7 or (kind == "sleepy" and 2.0 or 2.1)
      local rx = kind == "wide" and 2.6 or 2.5
      local m = c:mask():ell(x, y, rx, ry)
      c:fill(m, P.white, {ol = 0.55, sh = 0, hl = 0, line = tS.deep})
      c:paint(c:mask():rect(x - 3, y - ry - 0.2, 6, 0.9), P.creamDark, m)
      local px = x + (o.look or 0.3)
      local pr = kind == "wide" and 1.25 or 1.5
      c:paint(c:mask():ell(px, y + 0.15, pr), iris, m)
      c:paint(c:mask():ell(px, y + 0.15, pr * 0.58), INK, m)
      c:paint(c:mask():ell(px - 0.6, y - 0.6, 0.48), P.white, m)
      if kind == "sleepy" then
        c:paint(c:mask():rect(x - 3.2, y - 3, 6.4, 3), tS.dark, m)
        c:stroke({x - 2.6, y + 0.1, x + 2.6, y + 0.1}, 0.9, INK, {straight = true})
        c:stroke({x - 2, y + 2.8, x, y + 3.4, x + 2, y + 2.8}, 0.6, tS.dark)
      else
        c:stroke({x - rx - 0.1, y - ry * 0.42, x, y - ry - 0.15, x + rx + 0.1, y - ry * 0.42}, 0.95, INK)
      end
      if o.lashes then
        c:stroke({x + s * rx * 0.8, y - 1.2, x + s * (rx + 1.5), y - 2.5}, 0.8, INK)
        c:stroke({x + s * rx * 0.4, y - 1.8, x + s * (rx + 0.5), y - 3.4}, 0.7, INK)
      end
      if o.shadow then
        c:stroke({x - rx, y - ry - 0.9, x, y - ry - 1.8, x + rx, y - ry - 0.9}, 1, o.shadow)
      end
      if o.age then c:stroke({x - 1.9, y + 2.9, x, y + 3.5, x + 1.9, y + 2.9}, 0.5, tS.dark) end
    end
  end
end

local function brows(c, o, w, hair)
  local col = o.browColor or (hair and mixc(hair, INK, 0.38)) or INK
  local d = 4.7 * w / 10
  local th = o.thickBrows and 2.1 or 1.35
  for _, s in ipairs({-1, 1}) do
    local x = CX + s * d
    local pts
    if o.brows == "angry" then pts = {x + s * 3.2, 15.8, x, 16.9, x - s * 2.8, 18.9}
    elseif o.brows == "raised" then pts = {x + s * 3, 16.2, x, 14.4, x - s * 2.6, 15.6}
    elseif o.brows == "sad" then pts = {x + s * 3.1, 18, x, 16.6, x - s * 2.5, 15.6}
    elseif o.brows == "sly" then pts = s < 0 and {x - 3, 17.6, x, 17.4, x + 2.8, 18.4} or {x - 2.6, 16.6, x + 0.4, 14.6, x + 3.2, 15.6}
    else pts = {x + s * 3.1, 17.6, x + s * 0.3, 16.2, x - s * 2.6, 17} end
    c:stroke(pts, th * 0.65, col, {wm = th, w1 = th * 0.8})
  end
end

local function nose(c, o, skin)
  local tS = skinTones(skin)
  local kind = o.nose or "round"
  local col = o.redNose and mixc(P.red, skin, 0.25) or mixc(skin, P.red, 0.10)
  local line = tS.deep
  col = skinTones(col)
  if kind == "button" then
    c:fill(c:mask():ell(24, 26, 1.7, 1.3), col, {ol = 0, sh = 0.7, hl = 0.4})
    c:stroke({22.6, 27.2, 24, 27.7, 25.5, 27}, 0.6, line)
  elseif kind == "long" then
    local m = c:mask():blob({23.4, 19.5, 25, 19.8, 25.8, 24, 27, 27, 25.6, 28.8, 22.6, 28.6, 21.6, 27, 22.8, 24})
    c:fill(m, col, {ol = 0.6, sh = 1, hl = 0.7, line = line})
    c:paint(c:mask():rect(22, 17, 4.6, 3.6), skin, m)
  elseif kind == "hook" then
    local m = c:mask():blob({23.2, 18.5, 25.6, 19.4, 27.6, 23.6, 27.2, 27.4, 24.8, 29.8, 23.6, 28, 22, 27.6, 22.4, 24})
    c:fill(m, col, {ol = 0.6, sh = 1.1, hl = 0.7, line = line})
    c:paint(c:mask():rect(22, 16.4, 4.6, 3.2), skin, m)
  elseif kind == "big" then
    local m = c:mask():ell(24, 26, 3.5, 3):ell(21, 27, 1.5, 1.3):ell(27, 27, 1.5, 1.3)
    c:fill(m, col, {ol = 0.6, sh = 1.3, hl = 0.8, line = line})
    c:paint(c:mask():ell(22.6, 24.7, 0.8, 0.55), col.hi)
  else
    local m = c:mask():ell(24, 25.8, 2.5, 2.1)
    c:fill(m, col, {ol = 0.55, sh = 1, hl = 0.7, line = line})
    c:stroke({23.2, 21.5, 22.9, 24}, 0.6, tS.dark)
    c:paint(c:mask():ell(23, 25, 0.6, 0.45), col.hi)
  end
end

local function mouth(c, o, skin)
  local tS = skinTones(skin)
  local kind = o.mouth or "flat"
  local y = 31
  local dark = P.hex("5c1f2e")
  if kind == "smile" then
    c:stroke({19.6, y - 1, 21.6, y + 0.7, 24, y + 1.2, 26.6, y + 0.6, 28.6, y - 1.2}, 1, INK)
    c:stroke({22.6, y + 2.8, 25.6, y + 2.8}, 0.6, tS.dark)
  elseif kind == "smirk" then
    c:stroke({20.6, y + 0.5, 24, y + 0.7, 27, y - 0.1, 29, y - 1.8}, 1, INK)
    c:stroke({29.4, y - 2.8, 30.2, y - 1.2}, 0.6, tS.dark)
  elseif kind == "grin" or kind == "laugh" then
    local m = c:mask():blob({18.8, y - 1.6, 24, y - 0.7, 29.2, y - 1.6, 28, y + 1.6, 24, kind == "laugh" and y + 4 or y + 2.9, 20, y + 1.6})
    c:fill(m, kind == "laugh" and dark or P.white, {ol = 0.8, sh = 0, hl = 0, line = INK})
    if kind == "laugh" then
      c:paint(c:mask():rect(18, y - 2, 12, 2.1), P.white, m); c:paint(c:mask():ell(24, y + 3.6, 2.6, 1.6), P.red, m)
    else
      for i = -2, 2 do c:stroke({24 + i * 1.9, y - 1, 24 + i * 1.9, y + 2.6}, 0.35, P.creamDark, {clip = m, straight = true}) end
      c:stroke({19.4, y + 0.6, 24, y + 1.2, 28.6, y + 0.6}, 0.4, P.creamDark, {clip = m})
      if o.goldTooth then c:paint(c:mask():rect(25.9, y - 1.6, 1.9, 3), P.gold, m) end
    end
  elseif kind == "lips" then
    local m = c:mask():blob({20, y, 22.4, y - 1.5, 24, y - 0.9, 25.6, y - 1.5, 28, y, 26, y + 1.9, 24, y + 2.3, 22, y + 1.9})
    c:fill(m, o.lipColor or P.red, {ol = 0.6, sh = 0.8, hl = 0.5})
    c:stroke({20.4, y + 0.1, 22.6, y + 0.3, 24, y + 0.7, 25.4, y + 0.3, 27.6, y + 0.1}, 0.65, dark)
    c:paint(c:mask():ell(22.8, y + 1.2, 0.8, 0.4), P.white)
  elseif kind == "o" then
    local m = c:mask():ell(24, y + 0.4, 2, 2.4)
    c:fill(m, dark, {ol = 0.7, sh = 0, hl = 0, line = INK}); c:paint(c:mask():ell(24, y + 2.2, 1.4, 1), P.red, m)
  elseif kind == "frown" then
    c:stroke({20.2, y + 1.6, 22, y + 0.2, 24, y - 0.2, 26, y + 0.2, 27.8, y + 1.6}, 1, INK)
    c:stroke({22.8, y + 2.6, 25.2, y + 2.6}, 0.6, tS.dark)
  elseif kind == "whistle" then
    c:fill(c:mask():ell(25, y + 0.4, 1.3, 1.1), dark, {ol = 0.7, sh = 0, hl = 0, line = INK})
  else
    c:stroke({20.6, y + 0.2, 24, y + 0.6, 27.6, y + 0.1}, 1, INK)
    c:stroke({22.6, y + 2.4, 25.4, y + 2.4}, 0.6, tS.dark)
  end
end

local function beard(c, o, jaw)
  if not o.beard then return end
  local w = jaw.w
  local m
  if o.beardStyle == "long" then
    m = c:mask():blob({24 - w, 23, 24 - w - 0.4, 31, 17.5, 39, 21.5, 45, 24, 47.4, 26.5, 45, 30.5, 39, 24 + w + 0.4, 31, 24 + w, 23, 24 + w - 2.4, 26.5, 28.5, 28.4, 24, 28.8, 19.5, 28.4, 24 - w + 2.4, 26.5})
  elseif o.beardStyle == "goatee" then
    m = c:mask():blob({21.2, 32.6, 24, 33.8, 26.8, 32.6, 27, 36, 24, 40.4, 21, 36})
  elseif o.beardStyle == "forked" then
    m = c:mask():blob({24 - w, 24, 24 - w, 31, 18, 37, 19, 43, 22.6, 40, 24, 37.8, 25.4, 40, 29, 43, 30, 37, 24 + w, 31, 24 + w, 24, 24 + w - 2.4, 27, 28.5, 28.6, 24, 29, 19.5, 28.6, 24 - w + 2.4, 27})
  else
    m = c:mask():blob({24 - w, 22.6, 24 - w - 0.6, 30, 24 - w + 2.6, 36.4, 24, 40.4, 24 + w - 2.6, 36.4, 24 + w + 0.6, 30, 24 + w, 22.6, 24 + w - 2.2, 26.4, 28.6, 28.4, 24, 28.8, 19.4, 28.4, 24 - w + 2.2, 26.4})
  end
  c:fill(m, o.beard, {ol = 0.9, sh = 2, deep = 0.9, hl = 0.9, tex = strands(0.9, 0.1)})
end

local function mustache(c, o)
  if not o.mustache then return end
  local col, kind = o.mustache, o.mustacheStyle or "normal"
  for _, s in ipairs({-1, 1}) do
    local X = function(v) return 24 + s * v end
    local m
    if kind == "big" then
      m = c:mask():blob({X(-0.4), 28, X(3), 27.2, X(6.6), 28.8, X(8.8), 32, X(8), 34, X(5.4), 32.4, X(2.4), 31.6, X(-0.4), 30.8})
    elseif kind == "curl" then
      m = c:mask():line({X(0), 29, X(3.4), 29.2, X(6.6), 30.4, X(9), 29, X(8.8), 26.8}, 2.4, 0.9, 2.2)
    elseif kind == "thin" then
      m = c:mask():line({X(0.6), 28.9, X(3), 29, X(6), 30.6}, 1.4, 0.7, 1.4)
    else
      m = c:mask():blob({X(-0.4), 28.2, X(3), 27.8, X(5.6), 29.4, X(6.8), 31.4, X(4), 31.4, X(1.4), 30.8, X(-0.4), 30.4})
    end
    c:fill(m, col, {ol = 0.8, sh = 1, hl = 0.6, tex = kind ~= "thin" and strands(1.2, s * 0.9) or nil})
  end
end

local function glasses(c, o, w)
  local g = o.glasses
  if not g then return end
  local d = 4.9 * w / 10
  if g == "mask" then
    local m = c:mask():blob({24 - w - 0.6, 18.6, 19.5, 17.4, 24, 19, 28.5, 17.4, 24 + w + 0.6, 18.6, 24 + w - 0.4, 23.6, 28.6, 25.4, 24, 23.2, 19.4, 25.4, 24 - w + 0.4, 23.6})
    m:cut():ell(CX - d, 21.3, 2.3, 1.7):ell(CX + d, 21.3, 2.3, 1.7)
    c:fill(m, P.hex("2c2638"), {ol = 0.7, sh = 1, hl = 0.8})
    return
  end
  if g == "mono" then
    local m = c:mask():ell(CX + d, 21.4, 4, 4); m:cut():ell(CX + d, 21.4, 2.9, 2.9)
    c:fill(m, P.gold, {ol = 0.6, sh = 0.6, hl = 0.6})
    c:tint(c:mask():ell(CX + d, 21.4, 2.9), function(r, gg, b) return r * 0.8 + 45, gg * 0.8 + 50, b * 0.8 + 52 end)
    c:stroke({CX + d + 3.6, 23.4, 34.6, 29, 33, 36, 30.6, 42}, 0.6, P.gold)
    return
  end
  for _, s in ipairs({-1, 1}) do
    local x = CX + s * d
    if g == "sun" then
      local m = c:mask():blob({x - 4, 18.8, x, 18.4, x + 4, 18.8, x + 3.6, 23, x, 25, x - 3.6, 23})
      c:fill(m, P.hex("251f33"), {ol = 0.8, sh = 0, hl = 0})
      c:stroke({x - 2.4, 22.6, x + 0.4, 19.6}, 0.9, P.hex("7a6fa0"), {clip = m, straight = true})
      c:stroke({x + 0.2, 23, x + 2, 21}, 0.6, P.hex("57507a"), {clip = m, straight = true})
    elseif g == "cat" then
      local m = c:mask():blob({x - s * 3.6, 19.4, x + s * 1, 18.4, x + s * 5.4, 16.8, x + s * 4, 22.6, x, 25, x - s * 3.4, 23})
      c:fill(m, o.glassesColor or P.pink, {ol = 0.7, sh = 0.7, hl = 0.5})
      c:fill(c:mask():blob({x - s * 2.4, 20.4, x + s * 1, 19.8, x + s * 3.6, 19.2, x + s * 2.8, 22.2, x, 23.8, x - s * 2.4, 22.4}), P.hex("251f33"), {ol = 0, sh = 0, hl = 0})
      c:stroke({x - 1.4, 22.2, x + 0.6, 20.2}, 0.7, P.hex("8a7fb0"), {straight = true})
    else
      local m
      if g == "round" then m = c:mask():ell(x, 21.6, 4.1); m:cut():ell(x, 21.6, 3.1)
      else m = c:mask():rrect(x - 4.2, 17.9, 8.4, 7.4, 1.4); m:cut():rrect(x - 3.2, 18.9, 6.4, 5.4, 0.8) end
      local lens = g == "round" and c:mask():ell(x, 21.6, 3.2) or c:mask():rrect(x - 3.3, 18.8, 6.6, 5.6, 0.8)
      c:tint(lens, function(r, gg, b) return r * 0.86 + 30, gg * 0.86 + 34, b * 0.86 + 38 end)
      c:fill(m, o.glassesColor or P.hex("3a3049"), {ol = 0.45, sh = 0, hl = 0.5})
      c:stroke({x - 2, 22.8, x - 0.4, 20}, 0.6, P.white, {clip = lens, straight = true})
    end
    c:stroke({x + s * 4, 20.4, CX + s * (w + 0.8), 19.8}, 0.9, INK, {straight = true})
  end
  c:stroke({CX - 1.6, 20.6, CX, 20, CX + 1.6, 20.6}, 1, o.glassesColor or INK)
end

---------------------------------------------------------------- capelli

-- Massa dietro la testa (chiome lunghe, chignon, crocchie).
local function hairBack(c, o, w)
  local h, st = o.hair, o.hairStyle
  if not h then return end
  local opt = {ol = 0.9, sh = 2.4, hl = 1, tex = strands(0.9, 0.1)}
  if st == "long" then
    c:fill(c:mask():blob({24, 6.6, 33, 9, 37.4, 17, 37.6, 28, 39, 38, 34, 42, 28, 40, 20, 40, 14, 42, 9, 38, 10.4, 28, 10.6, 17, 15, 9}), h, opt)
  elseif st == "updo" then
    c:fill(c:mask():blob({24, -0.6, 31.6, 1.4, 34, 7, 31, 12, 17, 12, 14, 7, 16.4, 1.4}), h, opt)
    c:fill(c:mask():blob({24, 6, 33.4, 9, 37, 17, 36, 26, 32, 30, 16, 30, 12, 26, 11, 17, 14.6, 9}), h, opt)
  elseif st == "bun" then
    c:fill(c:mask():ell(24, 5.4, 5.4, 4.8), h, opt)
    c:fill(c:mask():blob({24, 6.6, 33.4, 9.4, 36, 17, 35, 25, 13, 25, 12, 17, 14.6, 9.4}), h, opt)
  elseif st == "curly" then
    local m = c:mask()
    for i = 0, 10 do
      local a = math.pi * (0.86 + i / 10 * 1.28)
      m:ell(24 + math.cos(a) * (w + 2.2), 18 + math.sin(a) * 10.8, 4.4)
    end
    m:ell(24, 14, w + 1, 8)
    c:fill(m, h, {ol = 0.9, sh = 2, hl = 1, tex = curls})
  elseif st == "bob" then
    c:fill(c:mask():blob({24, 6.6, 33.8, 9, 37.6, 17, 38, 28, 35.4, 33, 30, 31, 18, 31, 12.6, 33, 10, 28, 10.4, 17, 14.2, 9}), h, opt)
  end
end

-- Attaccatura davanti: si disegna sopra il viso.
local function hairFront(c, o, w, face)
  local h, st = o.hair, o.hairStyle or "short"
  if not h then return end
  local opt = {ol = 0.8, sh = 1.4, hl = 1, tex = strands(0.9, 0.2)}
  local L, R = 24 - w - 0.7, 24 + w + 0.7
  if st == "bald" then
    for _, s in ipairs({-1, 1}) do
      c:fill(c:mask():blob({24 + s * (w + 0.4), 16, 24 + s * (w + 2.6), 19, 24 + s * (w + 2.4), 24, 24 + s * (w + 0.2), 26.4, 24 + s * (w - 1.6), 22, 24 + s * (w - 1.2), 18}), h, opt)
    end
    local t = skinTones(o.skin or P.skin)
    c:stroke({19, 12.6, 21, 10.8, 23.4, 10.2}, 1, t.hi)
  elseif st == "side" then
    c:fill(c:mask():blob({L, 23, L - 0.6, 15, 17, 8, 25, 6.2, 33, 8.6, R + 0.6, 15, R, 23, R - 1.6, 17.6, 31, 13.8, 24, 14.6, 18.4, 12.8, L + 2.2, 17.6}), h, opt)
    c:stroke({18.6, 12.4, 20, 9.2, 22.6, 7.2}, 0.7, Ink.tones(h).deep)
  elseif st == "long" then
    c:fill(c:mask():blob({L - 0.6, 27, L - 1, 15, 17, 8, 24, 6.4, 31, 8, R + 1, 15, R + 0.6, 27, R - 1.8, 20, 29.6, 14.4, 24, 11.2, 18.4, 14.4, L + 1.8, 20}), h, opt)
  elseif st == "bowl" then
    c:fill(c:mask():blob({L - 1, 23.4, L - 1.2, 14, 17, 7.6, 24, 6, 31, 7.6, R + 1.2, 14, R + 1, 23.4, R - 1.4, 18.6, 24, 16.8, L + 1.4, 18.6}), h, opt)
  elseif st == "spiky" then
    c:fill(c:mask():poly({L - 0.4, 21, L - 2.6, 13.6, L + 1.4, 13.4, 14.6, 4.6, 19.6, 7.8, 23, 0.8, 26.4, 7, 32, 2.8, 31.8, 9, 38, 8.6, R + 0.6, 14, R + 2.2, 19, R - 0.8, 21, R - 2, 15.8, 28.4, 16.4, 26, 13.2, 23, 16.8, 20.4, 13.4, 17.6, 16.6, L + 1.8, 15.6}), h, opt)
  elseif st == "curly" then
    local m = c:mask()
    for i = 0, 6 do m:ell(24 - w + 0.6 + i * (w * 2 - 1.2) / 6, 11.6 - math.sin(i / 6 * math.pi) * 2.2, 3.1) end
    c:fill(m, h, {ol = 0.8, sh = 1.4, hl = 0.8, tex = curls})
  elseif st == "updo" or st == "bun" then
    c:fill(c:mask():blob({L - 0.2, 22, L - 0.6, 15, 17.4, 8.4, 24, 6.8, 30.6, 8.4, R + 0.6, 15, R + 0.2, 22, R - 1.4, 17, 29.5, 12.6, 24, 11.6, 18.5, 12.6, L + 1.4, 17}), h, opt)
  elseif st == "bob" then
    c:fill(c:mask():blob({L - 1.2, 27, L - 1.2, 14, 17, 7.6, 24, 6, 31, 7.6, R + 1.2, 14, R + 1.2, 27, R - 1.2, 18.4, 30, 15.4, 24, 16.2, 18, 15.4, L + 1.2, 18.4}), h, opt)
  else -- short
    c:fill(c:mask():blob({L, 22, L - 0.4, 14.6, 17, 8.2, 24, 6.6, 31, 8.2, R + 0.4, 14.6, R, 22, R - 1.6, 16.4, 30, 12.8, 24, 13.4, 18, 12.8, L + 1.6, 16.4}), h, opt)
  end
end

---------------------------------------------------------------- cappelli

local HATS = {}

local function brimShadow(c, face, y)
  c:tint(c:mask():poly({10, y, 38, y, 38, y + 2.2, 24, y + 3, 10, y + 2.2}), function(r, g, b) return r * 0.66, g * 0.60, b * 0.72 end, face)
end

function HATS.cap(c, h, w, face)
  brimShadow(c, face, 14)
  c:fill(c:mask():blob({24 - w - 2, 13.4, 24 - w - 0.4, 6.8, 20, 3.4, 28, 3, 24 + w + 0.6, 6.4, 24 + w + 2.2, 12.6, 30, 14.4, 18, 14.8}), h.c, {ol = 0.9, sh = 2.4, deep = 1, hl = 1.1, tex = function(x, y, t)
    if (math.floor(x * 1.3) + math.floor(y * 1.3)) % 4 == 0 and t == "base" then return "dark" end
    return t
  end})
  c:fill(c:mask():blob({24 - w - 3, 13.8, 18, 12.4, 27, 13.2, 31, 15.6, 22, 17, 24 - w - 2.4, 16}), mixc(h.c, INK, 0.2), {ol = 0.9, sh = 1.1, hl = 0.8})
  c:fill(c:mask():ell(24.6, 3.3, 1.5, 1), h.c, {ol = 0.7, sh = 0.6, hl = 0.4})
end

function HATS.fedora(c, h, w, face)
  brimShadow(c, face, 14.4)
  local crown = c:mask():blob({24 - w + 0.6, 13.4, 24 - w + 1.4, 6, 19, 1.8, 24, 4, 29, 1.6, 24 + w - 1.4, 6, 24 + w - 0.6, 13.4})
  c:fill(crown, h.c, {ol = 0.9, sh = 2.2, hl = 1.1})
  c:stroke({24, 4, 23.6, 8.6}, 1, Ink.tones(h.c).deep, {clip = crown})
  c:fill(c:mask():poly({24 - w + 0.4, 10, 24 + w - 0.4, 10, 24 + w - 0.2, 13.6, 24 - w + 0.2, 13.6}), h.c2, {ol = 0.5, sh = 0.9, hl = 0.6})
  c:fill(c:mask():blob({24 - w - 5.6, 12, 24 - w, 12.8, 24, 14, 24 + w, 12.8, 24 + w + 5.6, 12, 24 + w + 2, 15.4, 24, 17, 24 - w - 2, 15.4}), h.c, {ol = 0.9, sh = 1.2, hl = 1})
end

function HATS.tophat(c, h, w, face)
  brimShadow(c, face, 13.4)
  c:fill(c:mask():blob({24 - w + 0.6, 12, 24 - w - 0.4, -3.6, 24, -4.8, 24 + w + 0.4, -3.6, 24 + w - 0.6, 12}), h.c, {ol = 0.9, sh = 2.6, hl = 1.2, tex = function(x, y, t)
    if x > 24 - w + 2.6 and x < 24 - w + 4 then return "hi" end
    return t
  end})
  c:fill(c:mask():poly({24 - w + 0.3, 7.6, 24 + w - 0.3, 7.6, 24 + w - 0.5, 11.8, 24 - w + 0.5, 11.8}), h.c2, {ol = 0.5, sh = 1, hl = 0.7})
  c:fill(c:mask():blob({24 - w - 4.6, 11, 24 - w, 11.8, 24, 12.6, 24 + w, 11.8, 24 + w + 4.6, 11, 24 + w + 2, 14, 24, 15.6, 24 - w - 2, 14}), h.c, {ol = 0.9, sh = 1.1, hl = 1})
end

function HATS.beret(c, h, w, face)
  brimShadow(c, face, 12.6)
  c:fill(c:mask():blob({24 - w - 3.4, 11.4, 24 - w - 2, 5.4, 20, 2, 30, 2.2, 24 + w + 3.6, 6.6, 24 + w + 1.4, 12, 30, 13, 16, 13.6}), h.c, {ol = 0.9, sh = 2.6, deep = 1.1, hl = 1.2})
  c:fill(c:mask():blob({24 - w - 1, 12, 24, 11.4, 24 + w + 0.6, 11.6, 24 + w + 0.2, 14, 24, 14.2, 24 - w - 0.6, 14.4}), mixc(h.c, INK, 0.3), {ol = 0.7, sh = 0.7, hl = 0.6})
  c:stroke({26, 2.4, 27.2, -0.6}, 1.3, INK); c:stroke({26, 2.4, 27.2, -0.4}, 0.7, h.c)
  if h.feather then Portrait.feather(c, 33.4, 11, 41, -2, h.feather) end
end

function HATS.earflap(c, h, w, face)
  brimShadow(c, face, 14.6)
  for _, s in ipairs({-1, 1}) do
    c:fill(c:mask():blob({24 + s * (w - 1.4), 11, 24 + s * (w + 3), 12.6, 24 + s * (w + 4.2), 20, 24 + s * (w + 2.6), 27.6, 24 + s * (w - 0.4), 27, 24 + s * (w - 1.6), 18}), h.c, {ol = 0.9, sh = 1.5, hl = 0.9, tex = plaid()})
  end
  c:fill(c:mask():blob({24 - w - 0.6, 12.6, 24 - w + 0.2, 6, 24, 2, 24 + w - 0.2, 6, 24 + w + 0.6, 12.6}), h.c, {ol = 0.9, sh = 2.2, hl = 1, tex = plaid()})
  c:fill(c:mask():blob({24 - w - 2, 9.6, 24, 8.4, 24 + w + 2, 9.6, 24 + w + 2, 15, 24, 15.6, 24 - w - 2, 15}), P.cream, {ol = 0.9, sh = 1.6, hl = 0.8, tex = curls})
end

function HATS.alpine(c, h, w, face)
  brimShadow(c, face, 14)
  c:fill(c:mask():blob({24 - w + 0.4, 13, 24 - w + 2, 5, 20, 0.8, 24, 2.4, 28.6, 1.2, 24 + w - 2, 6, 24 + w - 0.4, 13}), h.c, {ol = 0.9, sh = 2.2, hl = 1.1})
  c:fill(c:mask():poly({24 - w + 0.6, 9.4, 24 + w - 0.6, 9.4, 24 + w - 0.3, 12.8, 24 - w + 0.3, 12.8}), h.c2, {ol = 0.5, sh = 0.8, hl = 0.6, tex = stripes(P.gold, false, 2.4)})
  c:fill(c:mask():blob({24 - w - 4.4, 13.4, 24 - w, 11.8, 24, 12.6, 24 + w, 11.8, 24 + w + 4.8, 10.4, 24 + w + 2, 14.8, 24, 16, 24 - w - 2, 15.4}), h.c, {ol = 0.9, sh = 1.2, hl = 1})
  if h.feather then Portrait.feather(c, 31.6, 11, 38.6, -4, h.feather) end
end

function HATS.scarf(c, h, w, face)
  brimShadow(c, face, 13.4)
  local tex = dots(h.c2 or P.white, 4.2)
  -- coda annodata sotto il mento
  local m = c:mask():blob({24, 3.6, 33, 6, 24 + w + 3.6, 14, 24 + w + 3.4, 25, 24 + w + 0.4, 34, 28, 38.4, 20, 38.4, 24 - w - 0.4, 34, 24 - w - 3.4, 25, 24 - w - 3.6, 14, 15, 6})
  m:cut():blob({24, 12.6, 30, 13.8, 24 + w - 0.8, 18.4, 24 + w - 0.6, 26, 29.4, 33.6, 24, 35.6, 18.6, 33.6, 24 - w + 0.6, 26, 24 - w + 0.8, 18.4, 18, 13.8})
  c:fill(m, h.c, {ol = 0.9, sh = 1.8, hl = 1, tex = tex})
  for _, s in ipairs({-1, 1}) do
    c:fill(c:mask():blob({24, 37.6, 24 + s * 4.4, 37.4, 24 + s * 7, 42.6, 24 + s * 3.6, 43.4}), h.c, {ol = 0.8, sh = 1, hl = 0.7, tex = tex})
  end
  c:fill(c:mask():ell(24, 38.2, 2, 1.7), h.c, {ol = 0.8, sh = 0.8, hl = 0.6})
end

function HATS.tiara(c, h)
  local m = c:mask():poly({15.6, 12.4, 16.4, 8.2, 19, 10.2, 20.4, 5.6, 22.6, 8.8, 24, 2.6, 25.4, 8.8, 27.6, 5.6, 29, 10.2, 31.6, 8.2, 32.4, 12.4, 28, 11.2, 24, 10.8, 20, 11.2})
  c:fill(m, P.gold, {ol = 0.8, sh = 0.9, hl = 0.7})
  c:fill(c:mask():ell(24, 7.6, 1.3, 1.6), h.c2 or P.pink, {ol = 0.5, sh = 0.5, hl = 0.5})
  for _, x in ipairs({20.4, 27.6}) do c:fill(c:mask():ell(x, 8.8, 0.8), P.cyan, {ol = 0.4, sh = 0.3, hl = 0.3}) end
end

function HATS.crown(c, h, w, face)
  brimShadow(c, face, 13)
  local m = c:mask():poly({24 - w + 0.2, 12.6, 24 - w - 2, 1, 24 - w + 3.2, 5.8, 19.6, -2.6, 21.8, 4.6, 24, -5, 26.2, 4.6, 28.4, -2.6, 24 + w - 3.2, 5.8, 24 + w + 2, 1, 24 + w - 0.2, 12.6, 24, 14})
  -- fodera
  c:fill(c:mask():ell(24, 5.4, w - 2, 4), h.c2 or P.red, {ol = 0, sh = 1, hl = 0})
  c:fill(m, P.gold, {ol = 0.9, sh = 1.7, deep = 0.7, hl = 1})
  for _, p in ipairs({{24 - w - 2, 0.6}, {19.6, -3}, {24, -5.4}, {28.4, -3}, {24 + w + 2, 0.6}}) do
    c:fill(c:mask():ell(p[1], p[2], 1.25), P.white, {ol = 0.6, sh = 0.6, hl = 0.3})
  end
  c:fill(c:mask():blob({24 - w, 8.8, 24, 10, 24 + w, 8.8, 24 + w, 13, 24, 14.6, 24 - w, 13}), P.goldDark, {ol = 0.6, sh = 0.8, hl = 0.6})
  c:fill(c:mask():ell(24, 12, 1.7, 1.5), h.c2 or P.red, {ol = 0.5, sh = 0.6, hl = 0.5})
  for _, s in ipairs({-1, 1}) do c:fill(c:mask():ell(24 + s * w * 0.55, 11.3, 1.1), h.c3 or P.cyan, {ol = 0.5, sh = 0.4, hl = 0.4}) end
end

function HATS.musketeer(c, h, w, face)
  brimShadow(c, face, 13.8)
  c:fill(c:mask():blob({24 - w + 1, 12, 24 - w + 1.6, 4.6, 24, 2.2, 24 + w - 1.6, 4.6, 24 + w - 1, 12}), h.c, {ol = 0.9, sh = 2, hl = 1})
  c:fill(c:mask():poly({24 - w + 0.8, 8.6, 24 + w - 0.8, 8.6, 24 + w - 0.6, 12, 24 - w + 0.6, 12}), h.c2 or P.gold, {ol = 0.5, sh = 0.8, hl = 0.6})
  c:fill(c:mask():blob({24 - w - 7.6, 8.6, 24 - w - 1, 12, 24, 12.4, 24 + w + 1, 11.4, 24 + w + 6.6, 5.2, 24 + w + 6, 11, 24 + w, 15.4, 24, 16, 24 - w, 16, 24 - w - 6, 13.4}), h.c, {ol = 0.9, sh = 1.4, hl = 1})
  c:fill(c:mask():rrect(20.6, 8, 4, 4.4, 0.8), P.goldDark, {ol = 0.5, sh = 0.6, hl = 0.6})
  Portrait.feather(c, 15.8, 9.6, 1, -3.4, h.feather or P.white, 3.4)
  Portrait.feather(c, 17.8, 9, 8.6, -5.6, mixc(h.feather or P.white, P.red, 0.5), 2.6)
end

function HATS.hood(c, h, w, face)
  local m = c:mask():blob({24.6, -5, 30, 0.6, 24 + w + 4, 9, 24 + w + 5.4, 22, 24 + w + 5.6, 36, 35, 43, 13, 43, 24 - w - 5.6, 36, 24 - w - 5.4, 22, 24 - w - 4, 9, 18.6, 0.6})
  m:cut():blob({24, 10.4, 30.6, 13, 24 + w - 0.4, 19.6, 24 + w - 0.4, 27, 30, 35.6, 24, 38, 18, 35.6, 24 - w + 0.4, 27, 24 - w + 0.4, 19.6, 17.4, 13})
  brimShadow(c, face, 12)
  c:fill(m, h.c, {ol = 0.9, sh = 2.8, deep = 1.2, hl = 1.2})
  if h.c2 then
    local rim = c:mask():blob({24, 9.2, 31.2, 12, 24 + w + 1, 19.4, 24 + w + 1, 27.4, 30.6, 36.8, 24, 39.2, 17.4, 36.8, 24 - w - 1, 27.4, 24 - w - 1, 19.4, 16.8, 12})
    rim:cut():blob({24, 10.8, 30.2, 13.4, 24 + w - 0.8, 19.8, 24 + w - 0.8, 27, 29.6, 35.2, 24, 37.6, 18.4, 35.2, 24 - w + 0.8, 27, 24 - w + 0.8, 19.8, 17.8, 13.4})
    c:fill(rim, h.c2, {ol = 0.3, sh = 0.6, hl = 0.5})
    -- stelle ricamate
    for _, p in ipairs({{24, 3.4, 2}, {34.6, 14, 1.3}, {13.4, 14, 1.3}, {37, 29, 1.2}, {11, 29, 1.2}}) do
      local s = {}
      for i = 0, 9 do
        local a, r = -math.pi / 2 + i * math.pi / 5, i % 2 == 0 and p[3] or p[3] * 0.45
        s[#s + 1] = p[1] + math.cos(a) * r; s[#s + 1] = p[2] + math.sin(a) * r
      end
      c:paint(c:mask():poly(s), h.c2)
    end
  end
end

function HATS.nightcap(c, h, w, face)
  brimShadow(c, face, 13)
  c:fill(c:mask():blob({24 - w, 12, 24 - w + 1, 4.6, 24, -1.6, 34, 0, 42, 7.6, 44, 17, 41.6, 18, 37.4, 11.4, 24 + w, 8.4, 24 + w, 12}), h.c, {ol = 0.9, sh = 2, hl = 1.1, tex = stripes(h.c2 or P.white, false, 4)})
  c:fill(c:mask():ell(42.6, 20.2, 3.2), P.white, {ol = 0.9, sh = 1.2, hl = 0.6, tex = curls})
  c:fill(c:mask():blob({24 - w - 1.4, 10.8, 24, 9, 24 + w + 1.4, 10.8, 24 + w + 1.2, 15, 24, 14.8, 24 - w - 1.2, 15}), P.white, {ol = 0.9, sh = 1.4, hl = 0.6, tex = curls})
end

function HATS.sailor(c, h, w, face)
  brimShadow(c, face, 13.4)
  c:fill(c:mask():blob({24 - w - 2.4, 8.6, 18, 2.8, 24, 1.8, 30, 2.8, 24 + w + 2.4, 8.6, 24 + w, 11.6, 24 - w, 11.6}), P.white, {ol = 0.9, sh = 2, hl = 0.8})
  c:fill(c:mask():poly({24 - w - 0.4, 9.4, 24 + w + 0.4, 9.4, 24 + w, 13.4, 24 - w, 13.4}), P.navy, {ol = 0.6, sh = 0.9, hl = 0.7})
  c:fill(c:mask():blob({24 - w + 0.4, 13.2, 24, 12.6, 24 + w - 0.4, 13.2, 24 + w - 2.4, 16.2, 24, 17, 24 - w + 2.4, 16.2}), P.hex("22202e"), {ol = 0.8, sh = 0.7, hl = 1})
  -- ancora dorata
  c:stroke({24, 7.6, 24, 12}, 0.9, P.gold, {straight = true}); c:stroke({21.6, 10, 22.2, 11.8, 24, 12.4, 25.8, 11.8, 26.4, 10}, 0.9, P.gold)
  c:stroke({22.6, 8.8, 25.4, 8.8}, 0.8, P.gold, {straight = true}); c:paint(c:mask():ell(24, 7, 0.9), P.gold)
end

function HATS.headband(c, h, w)
  c:fill(c:mask():blob({24 - w - 0.4, 12.6, 24, 11, 24 + w + 0.4, 12.6, 24 + w + 0.4, 16.2, 24, 15, 24 - w - 0.4, 16.2}), h.c, {ol = 0.8, sh = 1, hl = 0.8})
  c:fill(c:mask():blob({24 + w, 13, 24 + w + 6, 10.4, 24 + w + 7.4, 14, 24 + w + 1, 15.8}), h.c, {ol = 0.8, sh = 0.9, hl = 0.7})
  c:fill(c:mask():blob({24 + w, 14.4, 24 + w + 5, 17, 24 + w + 5, 22, 24 + w + 2.4, 20.4}), h.c, {ol = 0.8, sh = 0.9, hl = 0.7})
  c:fill(c:mask():ell(24, 13, 1.8), P.gold, {ol = 0.5, sh = 0.6, hl = 0.5})
end

function HATS.bandana(c, h, w, face)
  brimShadow(c, face, 13)
  local tex = dots(h.c2 or P.white, 4)
  c:fill(c:mask():blob({24 + w - 1, 8, 24 + w + 6, 7.6, 24 + w + 7, 12, 24 + w + 1, 12}), h.c, {ol = 0.8, sh = 1, hl = 0.7, tex = tex})
  c:fill(c:mask():blob({24 + w - 1, 11, 24 + w + 5, 14, 24 + w + 4.4, 19.6, 24 + w + 0.6, 15}), h.c, {ol = 0.8, sh = 1, hl = 0.7, tex = tex})
  c:fill(c:mask():blob({24 - w - 0.8, 14.6, 24 - w - 0.2, 8, 24, 3.4, 24 + w + 0.2, 8, 24 + w + 0.8, 14.6, 24, 12.6}), h.c, {ol = 0.9, sh = 2, hl = 1.1, tex = tex})
end

-- Piuma ad arco da (x0, y0) alla punta (x1, y1).
function Portrait.feather(c, x0, y0, x1, y1, col, w)
  w = w or 2.8
  local mx, my = (x0 + x1) / 2, (y0 + y1) / 2
  local dx, dy = x1 - x0, y1 - y0
  local l = math.sqrt(dx * dx + dy * dy)
  local nx, ny = -dy / l, dx / l
  local bend = l * 0.16
  local qx, qy = mx + nx * bend, my + ny * bend
  c:fill(c:mask():blob({x0, y0, qx + nx * w * 0.5 - dx * 0.12, qy + ny * w * 0.5 - dy * 0.12, x1 - dx * 0.12 + nx * w * 0.5, y1 - dy * 0.12 + ny * w * 0.5, x1, y1,
    x1 - dx * 0.16 - nx * w * 0.5, y1 - dy * 0.16 - ny * w * 0.5, qx - nx * w * 0.5 - dx * 0.14, qy - ny * w * 0.5 - dy * 0.14}), col, {ol = 0.8, sh = 1, hl = 0.6})
  c:stroke({x0, y0, qx, qy, x1 - dx * 0.08, y1 - dy * 0.08}, 0.55, Ink.tones(col).deep)
end

---------------------------------------------------------------- insieme

-- Solo la testa (collo escluso): serve anche alle figure delle carte.
function Portrait.head(c, o)
  local jaw = JAWS[o.jaw or "round"]
  local w = jaw.w
  local skin = o.skin or P.skin
  local tS = skinTones(skin)
  -- orecchie
  for _, s in ipairs({-1, 1}) do
    local ear = c:mask():ell(CX + s * (w + 0.6), 22.8, 2.3, 3.1)
    c:fill(ear, tS, {ol = 0.8, sh = 1, hl = 0.6})
    c:stroke({CX + s * (w + 1), 21.4, CX + s * (w + 1.6), 23, CX + s * (w + 0.8), 24.2}, 0.6, tS.dark, {clip = ear})
  end
  local face = c:mask():blob(jaw.pts)
  c:fill(face, tS, {ol = 0.9, sh = 2.4, deep = 0.7, hl = 1.2})
  -- guance
  local ck = o.cheeks and 0.42 or 0.14
  for _, s in ipairs({-1, 1}) do
    local m = c:mask():ell(CX + s * w * 0.58, 26.8, 2.5, 1.7)
    c:tint(m, function(r, g, b, x, y)
      if ck < 0.3 and (x + y) % 2 == 1 then return r, g, b end
      return r + (226 - r) * ck, g + (92 - g) * ck, b + (96 - b) * ck
    end, face)
  end
  if o.age then
    c:stroke({18.6, 26.2, 17.8, 28.4, 18.6, 30.6}, 0.6, tS.dark, {clip = face}); c:stroke({29.4, 26.2, 30.2, 28.4, 29.4, 30.6}, 0.6, tS.dark, {clip = face})
    c:stroke({20, 13.6, 24, 12.9, 28, 13.6}, 0.6, tS.dark, {clip = face})
  end
  if o.freckles then
    for _, p in ipairs({{17.6, 25}, {19.4, 26.4}, {18.2, 27.4}, {30.4, 25}, {28.6, 26.4}, {29.8, 27.4}}) do c:paint(c:mask():ell(p[1], p[2], 0.4), tS.deep) end
  end
  if o.stubble then
    local m = c:mask():blob({CX - w, 25, CX - w + 2, 33, 24, 36.4, CX + w - 2, 33, CX + w, 25, 29, 28.4, 19, 28.4})
    c:tint(m, function(r, g, b, x, y) if (x + y) % 2 == 0 then return r * 0.78, g * 0.74, b * 0.80 end return r, g, b end, face)
  end
  eyes(c, o, w, skin)
  if o.mole then c:paint(c:mask():ell(28.8, 29.2, 0.65), INK) end
  beard(c, o, jaw)
  mouth(c, o, skin)
  mustache(c, o)
  nose(c, o, skin)
  hairFront(c, o, w, face)
  brows(c, o, w, o.hair)
  if o.hat then HATS[o.hat.type](c, o.hat, w, face) end
  glasses(c, o, w)
  if o.earrings then
    for _, s in ipairs({-1, 1}) do
      c:fill(c:mask():ell(CX + s * (w + 1.4), 27.6, 1.3, 1.7), o.earrings == true and P.gold or o.earrings, {ol = 0.6, sh = 0.6, hl = 0.6})
    end
  end
  return face
end

-- Ritratto completo. La tela deve essere già posizionata con at().
function Portrait.draw(c, o)
  local jaw = JAWS[o.jaw or "round"]
  hairBack(c, o, jaw.w)
  if o.highcollar then
    c:fill(c:mask():blob({12, 44, 13, 30, 24, 33, 35, 30, 36, 44}), mixc(o.highcollar == true and P.brown or o.highcollar, INK, 0.35), {ol = 0.9, sh = 0, hl = 0})
  end
  local body = torso(c, o)
  neck(c, o.skin or P.skin)
  clothes(c, o, body)
  Portrait.head(c, o)
  if o.over then o.over(c) end
end

Portrait.hairBack = hairBack
Portrait.skinTones = skinTones
Portrait.JAWS = JAWS
Portrait.tex = {strands = strands, curls = curls, plaid = plaid, stripes = stripes, dots = dots}

return Portrait

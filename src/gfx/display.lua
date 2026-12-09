-- Canvas 480x270, scala con bande nere, sfondo a vortice e filtro CRT.
-- Le funzioni pure (layout, barrel, toGame) non toccano love.graphics.

local Palette = require("src.gfx.palette")
local Shaders = require("src.gfx.shaders")

-- Le coordinate di gioco restano 480x270; il canvas interno è RES volte più
-- grande, così sprite rifiniti, testo e movimenti hanno mezzo pixel di dettaglio.
local Display = {W = 480, H = 270, RES = 2}

Display.shaderOk = false
Display.crt = "pieno"
Display.time = 0

local testWindow = nil  -- {w, h, k} nei test

local CURV = {spento = 0, leggero = 0.03, pieno = 0.06}
local INTENSITY = {spento = 0, leggero = 0.5, pieno = 1}

function Display.curvatureFor(crt)
  return CURV[crt] or 0
end

function Display.layout(winW, winH)
  local scale = math.min(winW / Display.W, winH / Display.H)
  local w, h = Display.W * scale, Display.H * scale
  return {scale = scale, ox = (winW - w) / 2, oy = (winH - h) / 2, w = w, h = h}
end

function Display.barrel(u, v, k)
  local cx, cy = u - 0.5, v - 0.5
  local r2 = cx * cx + cy * cy
  return u + cx * r2 * k * 4, v + cy * r2 * k * 4
end

function Display._setWindowForTest(w, h, k)
  if w == nil then testWindow = nil else testWindow = {w = w, h = h, k = k} end
end

local function windowSize()
  if testWindow then return testWindow.w, testWindow.h end
  return love.graphics.getDimensions()
end

local function currentCurvature()
  if testWindow then return testWindow.k end
  if not Display.shaderOk then return 0 end
  return Display.curvatureFor(Display.crt)
end

-- Da coordinate della finestra a coordinate di gioco. Fuori dall'immagine
-- (bande nere, bordi curvati) restituisce nil, oppure con clamp = true il
-- punto più vicino sul bordo: serve a non perdere il rilascio di un trascinamento.
local function clamp01(x) return math.max(0, math.min(1, x)) end

function Display.toGame(sx, sy, clamp)
  local w, h = windowSize()
  local l = Display.layout(w, h)
  local u = (sx - l.ox) / l.w
  local v = (sy - l.oy) / l.h
  if u < 0 or u > 1 or v < 0 or v > 1 then
    if not clamp then return nil end
    u, v = clamp01(u), clamp01(v)
  end
  u, v = Display.barrel(u, v, currentCurvature())
  if u < 0 or u > 1 or v < 0 or v > 1 then
    if not clamp then return nil end
    u, v = clamp01(u), clamp01(v)
  end
  return u * Display.W, v * Display.H
end

-- Colori del vortice, con transizione morbida tra i temi.
local themeCur = nil
local themeTarget = nil

function Display.setTheme(name)
  local t = Palette.themes[name] or Palette.themes.normal
  themeTarget = {}
  for i = 1, 3 do themeTarget[i] = {t[i][1], t[i][2], t[i][3]} end
  if not themeCur then
    themeCur = {}
    for i = 1, 3 do themeCur[i] = {t[i][1], t[i][2], t[i][3]} end
  end
end

function Display.init()
  Display.canvas = love.graphics.newCanvas(Display.W * Display.RES, Display.H * Display.RES)
  Display.canvas:setFilter("nearest", "nearest")
  local img = love.image.newImageData(1, 1)
  img:setPixel(0, 0, 1, 1, 1, 1)
  Display.white = love.graphics.newImage(img)
  local ok1, swirl = pcall(love.graphics.newShader, Shaders.SWIRL)
  local ok2, crt = pcall(love.graphics.newShader, Shaders.CRT)
  Display.shaderOk = ok1 and ok2
  if Display.shaderOk then
    Display.swirl, Display.crtShader = swirl, crt
  else
    print("Shader non disponibili: " .. tostring(swirl) .. " / " .. tostring(crt))
  end
  local ok3, shine = pcall(love.graphics.newShader, Shaders.SHINE)
  Display.shine = ok3 and shine or nil
  Display.setTheme("normal")
end

-- Disegna con il riflesso che scorre (se lo shader c'è). phase sfasa i riflessi.
function Display.withShine(fn, strength, phase)
  local s = Display.shine
  if not s then return fn() end
  love.graphics.setShader(s)
  s:send("time", Display.time + (phase or 0))
  s:send("strength", strength or 1)
  fn()
  love.graphics.setShader()
end

function Display.update(dt)
  Display.time = Display.time + dt
  if themeCur and themeTarget then
    local k = math.min(1, dt * 2.5)
    for i = 1, 3 do
      for c = 1, 3 do
        themeCur[i][c] = themeCur[i][c] + (themeTarget[i][c] - themeCur[i][c]) * k
      end
    end
  end
end

-- Inizia il fotogramma: canvas attivo con lo sfondo già disegnato.
function Display.begin()
  love.graphics.setCanvas(Display.canvas)
  love.graphics.clear(0, 0, 0, 1)
  love.graphics.setColor(1, 1, 1, 1)
  if Display.shaderOk then
    love.graphics.setShader(Display.swirl)
    Display.swirl:send("time", Display.time)
    Display.swirl:send("colA", themeCur[1])
    Display.swirl:send("colB", themeCur[2])
    Display.swirl:send("colC", themeCur[3])
    love.graphics.draw(Display.white, 0, 0, 0, Display.W * Display.RES, Display.H * Display.RES)
    love.graphics.setShader()
  else
    for y = 0, Display.H - 1, 6 do
      local t = y / Display.H
      local a, b = themeCur[1], themeCur[2]
      love.graphics.setColor(a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t, 1)
      love.graphics.rectangle("fill", 0, y * Display.RES, Display.W * Display.RES, 6 * Display.RES)
    end
    love.graphics.setColor(1, 1, 1, 1)
  end
  love.graphics.push()
  love.graphics.scale(Display.RES, Display.RES)
end

-- Chiude il fotogramma: canvas a schermo, con il CRT se attivo.
function Display.finish()
  love.graphics.pop()
  love.graphics.setCanvas()
  love.graphics.clear(0, 0, 0, 1)
  love.graphics.setColor(1, 1, 1, 1)
  local w, h = love.graphics.getDimensions()
  local l = Display.layout(w, h)
  local useCrt = Display.shaderOk and Display.crt ~= "spento"
  if useCrt then
    love.graphics.setShader(Display.crtShader)
    Display.crtShader:send("curvature", Display.curvatureFor(Display.crt))
    Display.crtShader:send("intensity", INTENSITY[Display.crt] or 1)
    Display.crtShader:send("time", Display.time)
  end
  love.graphics.draw(Display.canvas, l.ox, l.oy, 0, l.scale / Display.RES, l.scale / Display.RES)
  love.graphics.setShader()
end

return Display

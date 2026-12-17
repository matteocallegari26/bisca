-- Canvas ad alta definizione, scala con bande nere, sfondo e filtro CRT.
-- Le funzioni pure (layout, resFor, windowSize, toGame) non toccano love.graphics.

local Palette = require("src.gfx.palette")
local Shaders = require("src.gfx.shaders")

-- Le coordinate di gioco restano 480x270; il canvas interno è RES volte più
-- grande (4 = 1920x1080) e cresce sugli schermi più definiti.
local Display = {W = 480, H = 270, RES = 4}

-- Densità dello sfondo: 960x540, ingrandito a pixel netti.
local BG = 2

Display.shaderOk = false
Display.crt = "pieno"
Display.time = 0

local testWindow = nil  -- {w, h} nei test

local INTENSITY = {spento = 0, leggero = 0.5, pieno = 1}

function Display.layout(winW, winH)
  local scale = math.min(winW / Display.W, winH / Display.H)
  local w, h = Display.W * scale, Display.H * scale
  return {scale = scale, ox = (winW - w) / 2, oy = (winH - h) / 2, w = w, h = h}
end

-- Densità del canvas per una finestra: mai sotto il Full HD, mai sopra il 4K.
function Display.resFor(winW, winH)
  return math.max(4, math.min(8, math.ceil(Display.layout(winW, winH).scale - 1e-6)))
end

-- A tutto schermo? Sul telefono sempre (senza barre di sistema), sul PC come
-- dice l'opzione.
function Display.fullscreen(setting)
  return require("src.platform").mobile() or setting == true
end

-- Finestra iniziale per uno schermo: multipli di mezzo della misura di gioco.
-- In alto e in basso resta posto per il titolo e la barra di Windows, che
-- crescono con il ridimensionamento dello schermo; ai lati si vede la scrivania.
function Display.windowSize(deskW, deskH)
  local free = math.max(80, deskH * 0.1)
  local k = math.max(1, math.floor(math.min((deskW - 40) / Display.W, (deskH - free) / Display.H) * 2) / 2)
  return Display.W * k, Display.H * k
end

-- Arrotonda una coordinata di gioco al pixel del canvas Full HD.
function Display.snap(v) return math.floor(v * 4 + 0.5) / 4 end

function Display._setWindowForTest(w, h)
  if w == nil then testWindow = nil else testWindow = {w = w, h = h} end
end

local function windowSize()
  if testWindow then return testWindow.w, testWindow.h end
  return love.graphics.getDimensions()
end

-- Da coordinate della finestra a coordinate di gioco. Sulle bande nere
-- restituisce nil, oppure con clamp = true il punto più vicino sul bordo:
-- serve a non perdere il rilascio di un trascinamento.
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
  return u * Display.W, v * Display.H
end

-- Tema dello sfondo, con transizione morbida tra colori e forma.
local themeCur = nil
local themeTarget = nil

local function copyTheme(t)
  local c = {shape = {t.shape[1], t.shape[2], t.shape[3], t.shape[4]}}
  for i = 1, 4 do c[i] = {t[i][1], t[i][2], t[i][3]} end
  return c
end

function Display.setTheme(name)
  local t = Palette.themes[name] or (name:sub(1, 4) == "boss" and Palette.themes.boss) or Palette.themes.normal
  themeTarget = copyTheme(t)
  if not themeCur then themeCur = copyTheme(themeTarget) end
end

-- Passa subito al tema chiesto, senza dissolvenza.
function Display.snapTheme()
  if themeTarget then themeCur = copyTheme(themeTarget) end
end

local function makeCanvas(res)
  Display.RES = res
  Display.canvas = love.graphics.newCanvas(Display.W * res, Display.H * res)
  Display.canvas:setFilter("linear", "linear")
end

function Display.init()
  makeCanvas(Display.resFor(windowSize()))
  Display.bg = love.graphics.newCanvas(Display.W * BG, Display.H * BG)
  Display.bg:setFilter("nearest", "nearest")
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
    for i = 1, 4 do
      for c = 1, 3 do
        themeCur[i][c] = themeCur[i][c] + (themeTarget[i][c] - themeCur[i][c]) * k
      end
      -- la velocità (4) moltiplica il tempo: cambiarla piano farebbe correre
      -- lo sfondo, quindi tutti i temi usano la stessa
      themeCur.shape[i] = themeCur.shape[i] + (themeTarget.shape[i] - themeCur.shape[i]) * k
    end
  end
end

-- Inizia il fotogramma: canvas attivo con lo sfondo già disegnato.
function Display.begin()
  local lg = love.graphics
  local res = Display.resFor(windowSize())
  if res ~= Display.RES then makeCanvas(res) end
  if Display.shaderOk then
    lg.setCanvas(Display.bg)
    lg.setColor(1, 1, 1, 1)
    lg.setShader(Display.swirl)
    Display.swirl:send("time", Display.time)
    Display.swirl:send("colA", themeCur[1])
    Display.swirl:send("colB", themeCur[2])
    Display.swirl:send("colC", themeCur[3])
    Display.swirl:send("colD", themeCur[4])
    Display.swirl:send("shape", themeCur.shape)
    lg.draw(Display.white, 0, 0, 0, Display.W * BG, Display.H * BG)
    lg.setShader()
  end
  lg.setCanvas(Display.canvas)
  lg.clear(0, 0, 0, 1)
  lg.setColor(1, 1, 1, 1)
  if Display.shaderOk then
    lg.draw(Display.bg, 0, 0, 0, Display.RES / BG, Display.RES / BG)
  else
    for y = 0, Display.H - 1, 6 do
      local t = y / Display.H
      local a, b = themeCur[1], themeCur[2]
      lg.setColor(a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t, 1)
      lg.rectangle("fill", 0, y * Display.RES, Display.W * Display.RES, 6 * Display.RES)
    end
    lg.setColor(1, 1, 1, 1)
  end
  lg.push()
  lg.scale(Display.RES, Display.RES)
end

-- Grana e sfarfallio del filtro CRT a un dato tempo. Si calcolano qui, dove i
-- numeri sono precisi, e arrivano allo shader già piccoli: sui telefoni lo
-- shader conta a mezza precisione e un numero che cresce col tempo diventava
-- infinito, e lo schermo nero.
function Display.crtNoise(t)
  local frame = math.floor(t * 24) % 61
  return (frame * 3.7) % 256, (frame * 1.3) % 256, 0.5 + 0.5 * math.sin((t * 47) % (2 * math.pi))
end

-- Chiude il fotogramma: canvas a schermo, con il CRT se attivo.
function Display.finish()
  local lg = love.graphics
  lg.pop()
  lg.setCanvas()
  lg.clear(0, 0, 0, 1)
  lg.setColor(1, 1, 1, 1)
  local w, h = lg.getDimensions()
  local l = Display.layout(w, h)
  local useCrt = Display.shaderOk and Display.crt ~= "spento"
  if useCrt then
    lg.setShader(Display.crtShader)
    Display.crtShader:send("intensity", INTENSITY[Display.crt] or 1)
    local gx, gy, flicker = Display.crtNoise(Display.time)
    Display.crtShader:send("grain", {gx, gy})
    Display.crtShader:send("flicker", flicker)
    Display.crtShader:send("line", math.max(2, math.floor(l.scale + 0.5)))
  end
  lg.draw(Display.canvas, l.ox, l.oy, 0, l.scale / Display.RES, l.scale / Display.RES)
  lg.setShader()
end

return Display

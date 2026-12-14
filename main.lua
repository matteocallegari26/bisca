-- Punto di ingresso di Bisca.
local Args = require("src.args")

G = {}

local mode = "game"
local smokeFrames = 0
local defaultErrorHandler = love.errorhandler or love.errhand

-- In modalità automatiche un errore stampa il messaggio ed esce con codice 1.
function love.errorhandler(msg)
  if mode == "smoke" or mode == "screenshot" or mode == "icon" or mode == "icons" or mode == "netplay" or mode == "server" then
    print("ERRORE: " .. tostring(msg))
    print(debug.traceback())
    os.exit(1)
  end
  if defaultErrorHandler then return defaultErrorHandler(msg) end
end

local function setupWindow(a)
  if mode == "netplay" then
    love.window.setMode(a.w or 960, a.h or 540, {resizable = true, vsync = 0})
    return
  end
  if mode == "screenshot" then
    local w, h = a.w or (a.phone and 1600 or 1920), a.h or (a.phone and 720 or 1080)
    love.window.setMode(w, h, {resizable = false, vsync = 0, borderless = true})
    return
  end
  if G.display.fullscreen(G.settings.get("fullscreen")) then
    love.window.setFullscreen(true, "desktop")
    return
  end
  local dw, dh = love.window.getDesktopDimensions()
  local w, h = G.display.windowSize(dw, dh)
  love.window.setMode(w, h, {resizable = true, minwidth = 480, minheight = 270, vsync = 1})
end

local function toggleFullscreen()
  local fs = not love.window.getFullscreen()
  love.window.setFullscreen(fs, "desktop")
  G.settings.set("fullscreen", fs)
end
G.toggleFullscreen = toggleFullscreen

-- Nuova partita o ripresa di quella salvata.
-- Nuova partita al tavolo, oppure la partita salvata che riprende dal negozio.
-- Restituisce false se il salvataggio non è valido (e lo cancella).
function G.startGame(continueSaved)
  local Run = require("src.core.run")
  local Save = require("src.save")
  if continueSaved then
    local t = Save.read("run")
    local run = type(t) == "table" and Run.deserialize(t.run or t) or nil
    if not run then
      Save.remove("run")
      return false
    end
    G.scenes.go("shop", {run = run})
    return true
  end
  Save.remove("run")   -- una nuova partita prende il posto di quella salvata
  G.scenes.go("table", {run = Run.new{seed = os.time()}})
  return true
end

-- Registra le scene e apre la prima (dopo che le immagini sono pronte).
local function startScenes(a)
  local scenes = require("src.ui.scenes")
  for _, name in ipairs({"title", "options", "rules", "pause", "language", "update", "transfer"}) do
    scenes.register(name, require("src.ui." .. name))
  end
  scenes.register("table", require("src.ui.table.table"))
  scenes.register("giroEnd", require("src.ui.giro_end"))
  scenes.register("shop", require("src.ui.shop"))
  scenes.register("gameOver", require("src.ui.gameover"))
  scenes.register("online", require("src.ui.online_menu"))
  scenes.register("room", require("src.ui.room"))
  scenes.register("netTable", require("src.ui.net_table"))
  scenes.register("netMenu", require("src.ui.net_menu"))
  G.scenes = scenes

  if mode == "screenshot" then
    G.tour = require("src.debug.tour")
    G.tour.run(a.dir, a.only)
  elseif mode == "netplay" then
    G.tour = require("src.debug.netplay")
    G.tour.run(a)
  else
    -- al primo avvio (nessuna lingua salvata) si sceglie la lingua
    scenes.switch(require("src.ui.language").startScene(G.settings), {first = true})
    if mode == "smoke" then smokeFrames = 60 end
  end
end

-- Server delle stanze per internet: niente finestra, solo una console.
local function startServer(port)
  local Server, Ports = require("src.net.server"), require("src.net.ports")
  local ok, s = pcall(Server.new, {port = port or Ports.port, peers = 1024, exact = true})
  if not ok then
    print("Server di Bisca: la porta " .. (port or Ports.port) .. " è occupata.")
    love.event.quit(1)
    return
  end
  io.stdout:setvbuf("no")
  print("Server di Bisca acceso sulla porta " .. s.port .. " (UDP). Chiudi questa finestra per spegnerlo.")
  G.server = s
end

function love.load(argv)
  local a = Args.parse(argv or {})
  mode = a.mode
  if a.mode == "server" then return startServer(a.port) end
  if a.mode == "test" then
    local T = require("tests.runner")
    local fails = T.run(a.filter)
    love.event.quit(fails > 0 and 1 or 0)
    return
  end
  if a.mode == "icons" then
    -- icone delle app per Android e iPhone, dal disegno del gioco
    local Icon = require("src.gfx.icon")
    local dir = a.path or "icons"
    for _, n in ipairs(Icon.SIZES) do
      local data = Icon.art(n)
      if Icon.IOS[n] then data = Icon.opaque(data) end
      local png = data:encode("png"):getString()
      local f = assert(io.open(dir .. "/icon-" .. n .. ".png", "wb"))
      f:write(png)
      f:close()
    end
    print(("icone scritte: %d in %s"):format(#Icon.SIZES, dir))
    love.event.quit(0)
    return
  end
  if a.mode == "icon" then
    -- l'icona si disegna dai dati (serve solo love.image): 16, 32, 48 e 256 px
    local Icon = require("src.gfx.icon")
    local imgs = {}
    for i, n in ipairs({16, 32, 48, 256}) do imgs[i] = Icon.art(n) end
    local path = a.path or "bisca.ico"
    local f = assert(io.open(path, "wb"))
    f:write(Icon.encode(imgs))
    f:close()
    print("icona scritta: " .. path)
    love.event.quit(0)
    return
  end

  love.graphics.setDefaultFilter("nearest", "nearest")
  love.graphics.setLineStyle("rough")

  G.mode = mode
  if a.phone then require("src.platform").force("Android") end
  if a.prefix then require("src.save").prefix = a.prefix end
  G.settings = require("src.settings")
  G.settings.load()
  local I18n = require("src.i18n")
  -- il giro di screenshot usa la lingua chiesta (italiano di partenza), il gioco quella salvata
  if mode == "screenshot" then I18n.set(a.lang or "it") else I18n.set(G.settings.get("lang") or "it") end
  G.display = require("src.gfx.display")
  setupWindow(a)
  pcall(function() love.window.setIcon(require("src.gfx.icon").art(64)) end)
  G.display.init()
  G.display.crt = G.settings.get("crt")
  G.fonts = require("src.gfx.font").build()
  love.graphics.setFont(G.fonts.small)
  G.sfx = require("src.audio.sfx")
  G.sfx.init()
  G.tween = require("src.gfx.tween").new()
  G.fx = require("src.gfx.fx").new()
  G.sprites = require("src.gfx.sprites")
  if mode == "game" then
    -- si chiede subito a GitHub qual è l'ultima versione (anche mentre si sceglie la lingua)
    G.updateChecked = true
    require("src.net.latest").check()
    -- le immagini si disegnano poco per volta, dietro la schermata di caricamento
    G.loading = require("src.ui.loading").new(G.sprites.build, function()
      G.loading = nil
      print("Bisca: pronto")       -- nel log (su Android: logcat), per le prove
      startScenes(a)
    end)
  else
    G.sprites.build()
    startScenes(a)
  end
end

-- Ogni tanto il server dice quanta gente c'è.
local lastCount = ""
local function updateServer()
  G.server:step(20)
  local players, rooms = 0, G.server.rooms.count
  for _ in pairs(G.server.links) do players = players + 1 end
  local count = players .. " collegati, " .. rooms .. " stanze"
  if count ~= lastCount then
    lastCount = count
    print(os.date("%H:%M:%S") .. "  " .. count)
  end
end

function love.update(dt)
  if mode == "test" then return end
  if mode == "server" then
    if G.server then updateServer() end
    return
  end
  if mode == "screenshot" then dt = 1 / 60 end
  G.display.update(dt)
  G.tween:update(dt)
  G.fx:update(dt)
  if G.loading then G.loading:update(dt); return end
  if mode == "game" then require("src.net.latest").update() end
  if G.online then G.online:update(dt) end
  if G.scenes then G.scenes.update(dt) end
  if G.tour then G.tour.update(dt) end
  if mode == "smoke" then
    smokeFrames = smokeFrames - 1
    if smokeFrames <= 0 then
      print("smoke ok (audio: " .. tostring(G.sfx.enabled) .. ")")
      love.event.quit(0)
    end
  end
end

function love.draw()
  if mode == "test" or mode == "server" then return end
  G.display.crt = G.settings.get("crt")
  G.display.begin()
  local dx, dy = G.fx:offset()
  love.graphics.push()
  love.graphics.translate(dx, dy)
  if G.loading then G.loading:draw() elseif G.scenes then G.scenes.draw() end
  G.fx:draw()
  love.graphics.pop()
  require("src.ui.widgets").drawTyping()     -- su telefono: il campo sopra la tastiera
  if G.debugDraw then G.debugDraw() end
  G.display.finish()
end

function love.keypressed(key)
  if key == "f11" or (key == "return" and love.keyboard.isDown("lalt", "ralt")) then
    -- nel giro di screenshot cambierebbe la misura delle immagini
    if mode ~= "screenshot" then toggleFullscreen() end
    return
  end
  if G.scenes then G.scenes.key(key, love.keyboard.isDown("lctrl", "rctrl")) end
end

function love.textinput(t)
  if G.scenes then G.scenes.text(t) end
end

-- Chiudendo il gioco gli altri lo sanno subito, senza aspettare.
function love.quit()
  if G.online then pcall(function() G.online:close() end); G.online = nil end
  if G.server then pcall(function() G.server:close() end); G.server = nil end
end

-- Movimento e rilascio fuori dall'immagine arrivano sul bordo più vicino:
-- un trascinamento che esce dallo schermo si chiude comunque.
function love.mousemoved(x, y)
  if not G.scenes then return end
  local gx, gy = G.display.toGame(x, y, true)
  G.scenes.pointer(gx, gy)
end

function love.mousepressed(x, y, button)
  if not G.scenes or button ~= 1 then return end
  local gx, gy = G.display.toGame(x, y)
  if gx then G.scenes.press(gx, gy) end
end

function love.mousereleased(x, y, button)
  if not G.scenes or button ~= 1 then return end
  local gx, gy = G.display.toGame(x, y, true)
  G.scenes.release(gx, gy)
end

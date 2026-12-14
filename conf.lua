-- Configurazione di LÖVE.
-- In modalità --test non si apre nessuna finestra: grafica e audio sono spenti.

local function hasArg(flag)
  if type(arg) ~= "table" then return false end
  for _, a in pairs(arg) do
    if a == flag then return true end
  end
  return false
end

-- prima di aprire qualunque finestra (vedi src/gfx/dpi.lua e src/gfx/appid.lua)
require("src.gfx.dpi").enable()
require("src.gfx.appid").enable()

function love.conf(t)
  t.identity = "Bisca"
  t.appendidentity = false
  t.version = "11.5"
  t.console = false

  t.window.title = "Bisca"
  t.window.width = 1440
  t.window.height = 810
  t.window.resizable = true
  t.window.minwidth = 480
  t.window.minheight = 270
  t.window.vsync = 1
  t.window.highdpi = false
  -- sul telefono la finestra è fissa: con una finestra ridimensionabile SDL
  -- segue il sensore e il gioco si girerebbe in verticale
  if love._os == "Android" or love._os == "iOS" then t.window.resizable = false end

  t.modules.joystick = false
  t.modules.physics = false
  t.modules.video = false
  t.modules.touch = false

  -- test e creazione delle icone: niente finestra, grafica né audio
  -- server per internet: solo una console con i messaggi
  if hasArg("--server") then t.console = true end
  if hasArg("--test") or hasArg("--make-icon") or hasArg("--make-icons") or hasArg("--server") then
    t.window = false
    t.modules.window = false
    t.modules.graphics = false
    t.modules.audio = false
  end
end

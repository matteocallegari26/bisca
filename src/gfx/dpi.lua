-- Windows, con il ridimensionamento dello schermo (125%, 150%...), ingrandisce da
-- sé i programmi che non dicono di saperlo gestire: il gioco a schermo intero
-- veniva stirato e le finestre grandi uscivano dai bordi. Qui glielo diciamo:
-- un pixel del gioco è un pixel dello schermo.
-- Va chiamato da conf.lua, prima che si apra una finestra.
local Dpi = {}

local PER_MONITOR_V2 = -4

function Dpi.enable()
  if not (jit and jit.os == "Windows") then return end
  pcall(function()
    local ffi = require("ffi")
    local user32 = ffi.load("user32")
    ffi.cdef[[
      int SetProcessDpiAwarenessContext(void *);
      int SetProcessDPIAware(void);
    ]]
    -- la prima c'è da Windows 10 1703; prima di allora basta l'altra
    local ok, done = pcall(function()
      return user32.SetProcessDpiAwarenessContext(ffi.cast("void *", PER_MONITOR_V2)) ~= 0
    end)
    if not (ok and done) then user32.SetProcessDPIAware() end
  end)
end

return Dpi

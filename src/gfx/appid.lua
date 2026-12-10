-- L'identità con cui Windows riconosce il gioco nella barra delle applicazioni.
-- Senza, lo mette sotto il motore ("LÖVE 11.5") e ne mostra l'icona, il cuore,
-- qualunque icona abbia la finestra. I collegamenti creati dall'installer hanno
-- la stessa identità (installer/bisca.iss).
-- Va chiamato da conf.lua, prima che si apra una finestra.
local AppId = {ID = "Bisca.Bisca"}

local function shell32()
  local ffi = require("ffi")
  pcall(ffi.cdef, [[
    long SetCurrentProcessExplicitAppUserModelID(const uint16_t *);
    long GetCurrentProcessExplicitAppUserModelID(uint16_t **);
    void CoTaskMemFree(void *);
  ]])
  return ffi, ffi.load("shell32")
end

local function windows() return jit and jit.os == "Windows" end

function AppId.enable()
  if not windows() then return end
  pcall(function()
    local ffi, shell = shell32()
    local id = ffi.new("uint16_t[?]", #AppId.ID + 1)      -- solo lettere semplici: un byte, un carattere
    for i = 1, #AppId.ID do id[i - 1] = AppId.ID:byte(i) end
    shell.SetCurrentProcessExplicitAppUserModelID(id)
  end)
end

-- L'identità impostata, o nil.
function AppId.current()
  if not windows() then return end
  local ok, s = pcall(function()
    local ffi, shell = shell32()
    local out = ffi.new("uint16_t *[1]")
    if shell.GetCurrentProcessExplicitAppUserModelID(out) ~= 0 then return nil end
    local t, i = {}, 0
    while out[0][i] ~= 0 do t[#t + 1] = string.char(out[0][i] % 256); i = i + 1 end
    ffi.load("ole32").CoTaskMemFree(out[0])
    return table.concat(t)
  end)
  return ok and s or nil
end

return AppId

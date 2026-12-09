-- Pila di scene. Si disegnano tutte dal basso verso l'alto (le scene sopra
-- fanno da finestra); aggiornamento e input vanno solo alla scena in cima.
local Scenes = {registry = {}, stack = {}}

function Scenes.reset()
  Scenes.registry, Scenes.stack = {}, {}
end

function Scenes.register(name, scene)
  scene.name = name
  Scenes.registry[name] = scene
end

function Scenes.clear()
  for i = #Scenes.stack, 1, -1 do
    local s = Scenes.stack[i]
    if s.leave then s:leave() end
  end
  Scenes.stack = {}
end

function Scenes.has(name)
  return Scenes.registry[name] ~= nil
end

function Scenes.current()
  return Scenes.stack[#Scenes.stack]
end

function Scenes.push(name, params)
  local s = assert(Scenes.registry[name], "scena sconosciuta: " .. tostring(name))
  table.insert(Scenes.stack, s)
  if s.enter then s:enter(params or {}) end
end

function Scenes.pop()
  local s = table.remove(Scenes.stack)
  if s and s.leave then s:leave() end
  local top = Scenes.current()
  if top and top.resume then top:resume() end
end

function Scenes.switch(name, params)
  Scenes.clear()
  Scenes.push(name, params)
end

local function top(method, ...)
  local s = Scenes.current()
  if s and s[method] then return s[method](s, ...) end
end

function Scenes.update(dt) top("update", dt) end
function Scenes.pointer(x, y) top("pointer", x, y) end
function Scenes.press(x, y) top("press", x, y) end
function Scenes.release(x, y) top("release", x, y) end
function Scenes.key(k) top("key", k) end

function Scenes.draw()
  for i, s in ipairs(Scenes.stack) do
    if s.draw then s:draw(i == #Scenes.stack) end
  end
end

return Scenes

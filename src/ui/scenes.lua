-- Pila di scene. Si disegnano tutte dal basso verso l'alto (le scene sopra
-- fanno da finestra); aggiornamento e input vanno solo alla scena in cima.
local Scenes = {registry = {}, stack = {}}

Scenes.cover, Scenes.going = 0, false

function Scenes.reset()
  Scenes.registry, Scenes.stack = {}, {}
  Scenes.cover, Scenes.going = 0, false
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
  s.appear = 1
  local tw = G and G.tween
  if #Scenes.stack > 1 and tw then
    s.appear = 0
    tw:to(s, 0.24, {appear = 1}, "backOut")
  end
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

-- Cambio di scena con la tendina a rombi: si chiude, cambia, si riapre.
-- Durante la tendina l'input è bloccato.
function Scenes.go(name, params)
  local tw = G and G.tween
  if not tw then return Scenes.switch(name, params) end
  if Scenes.going then return end
  Scenes.going = true
  tw:to(Scenes, 0.28, {cover = 1}, "quadOut", function()
    Scenes.switch(name, params)
    tw:to(Scenes, 0.34, {cover = 0}, "quadIn", function() Scenes.going = false end)
  end)
end

local function top(method, ...)
  local s = Scenes.current()
  if s and s[method] then return s[method](s, ...) end
end

-- Si aggiorna la scena in cima; sotto, solo quelle "live" (il tavolo in rete
-- va avanti anche con il menu aperto).
function Scenes.update(dt)
  local list = {}
  for i, s in ipairs(Scenes.stack) do list[i] = s end
  for i = 1, #list - 1 do if list[i].live then list[i]:update(dt) end end
  if #list > 0 and Scenes.current() == list[#list] then top("update", dt) end
end
function Scenes.text(t) if not Scenes.going then top("text", t) end end
function Scenes.pointer(x, y) top("pointer", x, y) end
function Scenes.press(x, y) if not Scenes.going then top("press", x, y) end end
function Scenes.release(x, y) if not Scenes.going then top("release", x, y) end end
function Scenes.key(k, ctrl) if not Scenes.going then top("key", k, ctrl) end end

function Scenes.draw()
  local lg = love.graphics
  for i, s in ipairs(Scenes.stack) do
    if s.draw then
      local a = s.appear or 1
      if a ~= 1 then
        local k = 0.86 + 0.14 * a
        lg.push()
        lg.translate(240, 135); lg.scale(k, k); lg.translate(-240, -135)
        s:draw(i == #Scenes.stack)
        lg.pop()
      else
        s:draw(i == #Scenes.stack)
      end
    end
  end
  Scenes.drawCover()
end

-- Tendina: rombi scuri che crescono da sinistra a destra.
function Scenes.drawCover()
  local c = Scenes.cover or 0
  if c <= 0 then return end
  local lg = love.graphics
  lg.setColor(0.05, 0.04, 0.08, 1)
  local cell = 16
  for cy = 0, 270 / cell + 1 do
    for cx = 0, 480 / cell do
      local k = math.max(0, math.min(1, c * 1.6 - cx * cell / 480 * 0.6))
      if k > 0 then
        local x, y, r = cx * cell + 8, cy * cell + 8, k * cell * 1.05
        lg.polygon("fill", x, y - r, x + r, y, x, y + r, x - r, y)
      end
    end
  end
  lg.setColor(1, 1, 1, 1)
end

return Scenes

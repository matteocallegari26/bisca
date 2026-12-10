-- Particelle (pool fisso), scritte fluttuanti e scossa dello schermo.
local P = require("src.gfx.palette")

local Fx = {}
Fx.__index = Fx

Fx.POOL = 512

local KINDS = {
  coin  = {colors = {P.gold, P.goldDark, P.white}, speed = {40, 110}, up = 70, gravity = 260, life = {0.5, 0.9}, size = 2},
  spark = {colors = {P.white, P.gold, P.orange}, speed = {50, 150}, up = 0, gravity = 40, life = {0.25, 0.5}, size = 1},
  chip  = {colors = {P.chips, P.mult, P.white}, speed = {30, 90}, up = 40, gravity = 180, life = {0.4, 0.8}, size = 2},
}

local function rand(a, b) return a + love.math.random() * (b - a) end

function Fx.new()
  local f = setmetatable({parts = {}, texts = {}, nextSlot = 1, shakeAmt = 0, shakeTime = 0, shakeDur = 0}, Fx)
  for i = 1, Fx.POOL do f.parts[i] = {alive = false} end
  return f
end

function Fx:burst(x, y, kind, n)
  local k = KINDS[kind] or KINDS.spark
  for _ = 1, n or 12 do
    local p = self.parts[self.nextSlot]
    self.nextSlot = self.nextSlot % Fx.POOL + 1
    local a = rand(0, math.pi * 2)
    local s = rand(k.speed[1], k.speed[2])
    p.alive = true
    p.x, p.y = x, y
    p.vx, p.vy = math.cos(a) * s, math.sin(a) * s - k.up
    p.gravity = k.gravity
    p.maxLife = rand(k.life[1], k.life[2])
    p.life = p.maxLife
    p.size, p.kind = k.size, kind
    p.spin, p.phase = rand(8, 18), rand(0, 6.28)
    p.color = k.colors[love.math.random(1, #k.colors)]
  end
end

function Fx:popText(text, x, y, color, opts)
  opts = opts or {}
  -- se lì vicino ce n'è un'altra appena nata, questa si mette sotto
  local moved = true
  while moved do
    moved = false
    for _, o in ipairs(self.texts) do
      if o.t < 0.35 and math.abs(o.x - x) < 12 and math.abs(o.y - y) < 10 then y = o.y + 10; moved = true end
    end
  end
  self.texts[#self.texts + 1] = {text = tostring(text), x = x, y = y, color = color or P.white,
    t = 0, dur = opts.dur or 0.8, big = opts.big ~= false}
end

function Fx:shake(amount, dur)
  local remaining = self.shakeDur > 0 and self.shakeAmt * (self.shakeTime / self.shakeDur) or 0
  self.shakeAmt = math.max(amount, remaining)
  self.shakeTime, self.shakeDur = dur, dur
end

function Fx:offset()
  if self.shakeTime <= 0 or self.shakeDur <= 0 then return 0, 0 end
  local amp = self.shakeAmt * (self.shakeTime / self.shakeDur)
  local function one()
    local v = math.floor((love.math.random() * 2 - 1) * amp + 0.5)
    return math.max(-amp, math.min(amp, v))
  end
  return one(), one()
end

function Fx:aliveCount()
  local n = 0
  for _, p in ipairs(self.parts) do if p.alive then n = n + 1 end end
  return n
end

function Fx:update(dt)
  for _, p in ipairs(self.parts) do
    if p.alive then
      p.vy = p.vy + p.gravity * dt
      p.x = p.x + p.vx * dt
      p.y = p.y + p.vy * dt
      p.life = p.life - dt
      if p.life <= 0 then p.alive = false end
    end
  end
  local keep = {}
  for _, t in ipairs(self.texts) do
    t.t = t.t + dt
    if t.t < t.dur then keep[#keep + 1] = t end
  end
  self.texts = keep
  if self.shakeTime > 0 then self.shakeTime = math.max(0, self.shakeTime - dt) end
end

-- Testo con contorno scuro (usato anche dai widget).
function Fx.printOutlined(text, x, y, color, alpha)
  local lg = love.graphics
  alpha = alpha or 1
  lg.setColor(P.ink[1], P.ink[2], P.ink[3], alpha)
  for _, d in ipairs({{-1, 0}, {1, 0}, {0, -1}, {0, 1}, {1, 1}}) do lg.print(text, x + d[1], y + d[2]) end
  lg.setColor(color[1], color[2], color[3], alpha)
  lg.print(text, x, y)
end

function Fx:draw()
  local lg = love.graphics
  for _, p in ipairs(self.parts) do
    if p.alive then
      local a = math.min(1, p.life / (p.maxLife * 0.4))
      local c = p.color
      if p.kind == "spark" then
        -- scintilla: scia lungo il moto, con la punta chiara
        lg.setColor(c[1], c[2], c[3], a)
        lg.setLineWidth(0.75)
        lg.line(p.x, p.y, p.x - p.vx * 0.035, p.y - p.vy * 0.035)
        lg.setColor(1, 1, 1, a); lg.rectangle("fill", p.x - 0.5, p.y - 0.5, 1, 1)
      else
        -- monete e fiches: dischi che girano in aria
        local w = math.max(0.35, math.abs(math.cos(p.life * p.spin + p.phase)))
        lg.setColor(P.ink[1], P.ink[2], P.ink[3], a); lg.ellipse("fill", p.x, p.y, 2.1 * w + 0.4, 2.1)
        lg.setColor(c[1], c[2], c[3], a); lg.ellipse("fill", p.x, p.y, 1.6 * w + 0.1, 1.6)
        lg.setColor(1, 1, 1, a * 0.45); lg.ellipse("fill", p.x - 0.3 * w, p.y - 0.4, 0.6 * w, 0.6)
      end
    end
  end
  lg.setLineWidth(1)
  local fonts = G and G.fonts
  local prev = lg.getFont()
  for _, t in ipairs(self.texts) do
    local k = t.t / t.dur
    local font = (t.big and fonts and fonts.big) or prev
    lg.setFont(font)
    local rise = 18 * (1 - (1 - k) * (1 - k))
    local alpha = k < 0.55 and 1 or (1 - (k - 0.55) / 0.45)
    local w = font:getWidth(t.text)
    Fx.printOutlined(t.text, math.floor(t.x - w / 2), math.floor(t.y - rise), t.color, alpha)
  end
  lg.setFont(prev)
  lg.setColor(1, 1, 1, 1)
end

return Fx

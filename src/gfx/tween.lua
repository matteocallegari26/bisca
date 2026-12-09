-- Tween numerici sui campi di una tabella, con velocità globale (opzione 1x/2x/4x).
local Tween = {}
Tween.__index = Tween

local function backOut(t)
  local s = 1.70158
  t = t - 1
  return t * t * ((s + 1) * t + s) + 1
end

local function elasticOut(t)
  if t <= 0 then return 0 end
  if t >= 1 then return 1 end
  return 2 ^ (-10 * t) * math.sin((t - 0.075) * (2 * math.pi) / 0.3) + 1
end

local function bounceOut(t)
  if t < 1 / 2.75 then return 7.5625 * t * t end
  if t < 2 / 2.75 then t = t - 1.5 / 2.75; return 7.5625 * t * t + 0.75 end
  if t < 2.5 / 2.75 then t = t - 2.25 / 2.75; return 7.5625 * t * t + 0.9375 end
  t = t - 2.625 / 2.75
  return 7.5625 * t * t + 0.984375
end

Tween.ease = {
  linear = function(t) return t end,
  quadIn = function(t) return t * t end,
  quadOut = function(t) return 1 - (1 - t) * (1 - t) end,
  cubicInOut = function(t)
    if t < 0.5 then return 4 * t * t * t end
    local f = -2 * t + 2
    return 1 - f * f * f / 2
  end,
  backOut = backOut,
  elasticOut = elasticOut,
  bounceOut = bounceOut,
}

function Tween.new()
  return setmetatable({list = {}, speed = 1}, Tween)
end

-- Anima i campi di obj verso target in dur secondi. Un nuovo tween sugli
-- stessi campi dello stesso oggetto sostituisce il precedente (senza callback).
function Tween:to(obj, dur, target, ease, onDone)
  for _, h in ipairs(self.list) do
    if h.obj == obj and not h.dead then
      for k in pairs(target) do h.target[k], h.from[k] = nil, nil end
      if next(h.target) == nil then h.dead = true end
    end
  end
  local from, to = {}, {}
  for k, v in pairs(target) do
    from[k] = obj[k]
    to[k] = v
  end
  local f = type(ease) == "function" and ease or Tween.ease[ease or "quadOut"] or Tween.ease.linear
  local h = {obj = obj, dur = math.max(dur or 0, 1e-6), t = 0, from = from, target = to, ease = f, onDone = onDone}
  self.list[#self.list + 1] = h
  return h
end

function Tween:update(dt)
  dt = dt * (self.speed or 1)
  local list = self.list
  self.list = {}
  local done = {}
  for _, h in ipairs(list) do
    if not h.dead then
      h.t = h.t + dt
      local p = math.min(1, h.t / h.dur)
      local e = h.ease(p)
      for k, b in pairs(h.target) do
        local a = h.from[k]
        if type(a) == "number" and type(b) == "number" and p < 1 then
          h.obj[k] = a + (b - a) * e
        else
          if p >= 1 then h.obj[k] = b end
        end
      end
      if p >= 1 then done[#done + 1] = h else self.list[#self.list + 1] = h end
    end
  end
  for _, h in ipairs(done) do
    if not h.dead then
      h.dead = true
      if h.onDone then h.onDone(h.obj) end
    end
  end
end

function Tween:cancel(obj)
  local keep = {}
  for _, h in ipairs(self.list) do
    if h.obj == obj then h.dead = true else keep[#keep + 1] = h end
  end
  self.list = keep
end

function Tween:clear()
  for _, h in ipairs(self.list) do h.dead = true end
  self.list = {}
end

function Tween:busy()
  for _, h in ipairs(self.list) do
    if not h.dead then return true end
  end
  return false
end

return Tween

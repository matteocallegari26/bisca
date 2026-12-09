-- Sequenza del punteggio: decide QUANDO scatta ogni passo (fiches × molt)
-- e chiama gli hook della scena, che si occupano di COME si vede.
local ScoringAnim = {}
ScoringAnim.__index = ScoringAnim

-- Pausa prima di ogni tipo di passo, a velocità 1×.
ScoringAnim.GAP = {base = 0, card = 0.15, cardJoker = 0.12, joker = 0.35}
ScoringAnim.FINAL_GAP = 0.5

-- Istante di ogni passo; plan.finalAt è il colpo finale "fiches × molt".
function ScoringAnim.plan(result, speed)
  speed = speed or 1
  local out, at = {}, 0
  for i, step in ipairs(result.steps or {}) do
    if i > 1 then at = at + (ScoringAnim.GAP[step.kind] or 0.15) end
    out[i] = {at = at / speed, step = step}
  end
  out.finalAt = (at + ScoringAnim.FINAL_GAP) / speed
  return out
end

-- hooks = {step = fn(step, i), final = fn(result)}; onDone si chiama una volta.
function ScoringAnim.play(result, onDone, hooks, speed)
  local a = setmetatable({result = result, onDone = onDone, hooks = hooks or {},
    plan = ScoringAnim.plan(result, speed), t = 0, next = 1, finished = false, skipped = false}, ScoringAnim)
  ScoringAnim.current = a
  return a
end

function ScoringAnim:active()
  return not self.finished
end

function ScoringAnim:finish()
  if self.finished then return end
  self.finished = true
  if self.hooks.final then self.hooks.final(self.result, self.skipped) end
  if ScoringAnim.current == self then ScoringAnim.current = nil end
  if self.onDone then self.onDone() end
end

function ScoringAnim:update(dt)
  if self.finished then return end
  self.t = self.t + dt
  while self.next <= #self.plan and self.plan[self.next].at <= self.t do
    local p = self.plan[self.next]
    if self.hooks.step then self.hooks.step(p.step, self.next) end
    self.next = self.next + 1
  end
  if self.next > #self.plan and self.t >= self.plan.finalAt then self:finish() end
end

-- Salta alla fine: i passi rimasti non si animano, il totale arriva subito.
function ScoringAnim:skip()
  if self.finished then return end
  self.skipped = true
  self.next = #self.plan + 1
  self:finish()
end

-- Forma a modulo: agisce sulla sequenza in corso, se c'è.
function ScoringAnim.skipCurrent()
  if ScoringAnim.current then ScoringAnim.current:skip() end
end

return ScoringAnim

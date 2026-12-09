-- Coda di passi asincroni: ogni passo è una funzione fn(done) oppure un'attesa.
local Seq = {}
Seq.__index = Seq

function Seq.new()
  return setmetatable({queue = {}, current = nil}, Seq)
end

function Seq:add(fn)
  self.queue[#self.queue + 1] = {fn = fn}
end

function Seq:wait(seconds)
  self.queue[#self.queue + 1] = {wait = seconds or 0, elapsed = 0}
end

function Seq:clear()
  self.queue = {}
  self.current = nil
end

function Seq:busy()
  return self.current ~= nil or #self.queue > 0
end

function Seq:update(dt)
  local budget = dt or 0
  for _ = 1, 10000 do
    local cur = self.current
    if cur then
      if cur.wait then
        cur.elapsed = cur.elapsed + budget
        budget = 0
        if cur.elapsed >= cur.wait then self.current = nil else return end
      elseif cur.done then
        self.current = nil
      else
        return
      end
    end
    if #self.queue == 0 then return end
    local step = table.remove(self.queue, 1)
    self.current = step
    if step.fn then
      step.fn(function() step.done = true end)
    end
  end
end

return Seq

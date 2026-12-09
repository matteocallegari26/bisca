-- Generatore casuale con seme (love.math) e utilità.
local Rng = {}

function Rng.new(seed)
  return love.math.newRandomGenerator(seed or os.time())
end

-- Mescola la lista sul posto (Fisher-Yates).
function Rng.shuffle(list, rng)
  for i = #list, 2, -1 do
    local j = rng:random(1, i)
    list[i], list[j] = list[j], list[i]
  end
  return list
end

-- Estrae un elemento con probabilità proporzionale a weightFn(item).
function Rng.weighted(rng, items, weightFn)
  local total = 0
  for _, it in ipairs(items) do total = total + math.max(0, weightFn(it)) end
  if total <= 0 then return items[rng:random(1, #items)] end
  local r = rng:random() * total
  local acc = 0
  local last
  for _, it in ipairs(items) do
    local w = math.max(0, weightFn(it))
    if w > 0 then
      acc = acc + w
      last = it
      if r < acc then return it end
    end
  end
  return last
end

return Rng

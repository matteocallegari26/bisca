-- Formattazione dei numeri per lo schermo.
local Fmt = {}

local function groupThousands(digits)
  local out = digits:reverse():gsub("(%d%d%d)", "%1."):reverse()
  if out:sub(1, 1) == "." then out = out:sub(2) end
  return out
end

-- Intero con il punto come separatore delle migliaia; da 1e15 in su "2,50e16".
function Fmt.int(n)
  n = math.floor(n or 0)
  local sign = ""
  if n < 0 then sign = "-"; n = -n end
  if n < 1e15 then
    return sign .. groupThousands(string.format("%.0f", n))
  end
  local exp = math.floor(math.log10(n))
  local m = n / 10 ^ exp
  local ms = string.format("%.2f", m)
  if tonumber(ms) >= 10 then
    exp = exp + 1
    ms = string.format("%.2f", n / 10 ^ exp)
  end
  return sign .. ms:gsub("%.", ",") .. "e" .. exp
end

return Fmt

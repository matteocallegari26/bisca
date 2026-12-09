-- Formattazione dei numeri per lo schermo. I separatori dipendono dalla
-- lingua (li imposta src/i18n.lua); di partenza quelli italiani.
local Fmt = {}

local THOUSANDS, DECIMAL = ".", ","

function Fmt.setSeparators(thousands, decimal)
  THOUSANDS, DECIMAL = thousands, decimal
end

local function groupThousands(digits)
  local out = digits:reverse():gsub("(%d%d%d)", "%1\0"):reverse()
  if out:sub(1, 1) == "\0" then out = out:sub(2) end
  return (out:gsub("%z", THOUSANDS))
end

-- Intero con il separatore delle migliaia; da 1e15 in su "2,50e16".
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
  return sign .. ms:gsub("%.", DECIMAL) .. "e" .. exp
end

-- Numero con al più due decimali ("4,5", "6,75"); gli interi e i numeri
-- enormi come Fmt.int.
function Fmt.num(v)
  v = v or 0
  if v == math.floor(v) or math.abs(v) >= 1e15 then return Fmt.int(v) end
  local s = string.format("%.2f", v):gsub("0+$", ""):gsub("%.$", "")
  local int, dec = s:match("^(-?%d+)%.?(%d*)$")
  local out = Fmt.int(tonumber(int))
  if tonumber(int) == 0 and v < 0 then out = "-0" end
  if dec ~= "" then out = out .. DECIMAL .. dec end
  return out
end

return Fmt

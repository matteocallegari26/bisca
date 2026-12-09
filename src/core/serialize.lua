-- Codifica deterministica di tabelle in un letterale Lua e decodifica sicura
-- (nessun accesso all'ambiente, nessun errore propagato).

local Serialize = {}

local function sortedKeys(t)
  local keys = {}
  for k in pairs(t) do keys[#keys + 1] = k end
  table.sort(keys, function(a, b)
    local ta, tb = type(a), type(b)
    if ta ~= tb then return ta < tb end
    return a < b
  end)
  return keys
end

local function encodeValue(v, out)
  local tv = type(v)
  if tv == "number" then
    if v ~= v or v == math.huge or v == -math.huge then
      out[#out + 1] = "0"
    elseif v == math.floor(v) and math.abs(v) < 2 ^ 53 then
      out[#out + 1] = string.format("%.0f", v)
    else
      out[#out + 1] = string.format("%.17g", v)
    end
  elseif tv == "string" then
    out[#out + 1] = string.format("%q", v)
  elseif tv == "boolean" then
    out[#out + 1] = v and "true" or "false"
  elseif tv == "table" then
    out[#out + 1] = "{"
    for _, k in ipairs(sortedKeys(v)) do
      local tk = type(k)
      if tk == "string" or tk == "number" then
        out[#out + 1] = "["
        encodeValue(k, out)
        out[#out + 1] = "]="
        encodeValue(v[k], out)
        out[#out + 1] = ","
      end
    end
    out[#out + 1] = "}"
  else
    out[#out + 1] = "nil"
  end
end

function Serialize.encode(tbl)
  local out = {}
  encodeValue(tbl, out)
  return table.concat(out)
end

function Serialize.decode(str)
  if type(str) ~= "string" or str == "" then return nil end
  local f = loadstring("return " .. str)
  if not f then return nil end
  setfenv(f, {})
  local ok, res = pcall(f)
  if ok and type(res) == "table" then return res end
  return nil
end

return Serialize

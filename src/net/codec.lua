-- Messaggi di rete: tabelle Lua ↔ testo. Il formato è nostro e il lettore ha
-- limiti su tutto, perché i dati arrivano da sconosciuti: niente loadstring.
--   numero n<cifre>;   testo s<lunghezza>:<byte>   vero t   falso f
--   tabella {<chiave><valore>...}   (chiavi: testo o numero intero)
local Codec = {MAX = 16384, MAX_DEPTH = 8, MAX_ITEMS = 2000}

local function enc(v, out)
  local ty = type(v)
  if ty == "number" then
    out[#out + 1] = v == math.floor(v) and string.format("n%d;", v) or string.format("n%.6g;", v)
  elseif ty == "string" then
    out[#out + 1] = "s" .. #v .. ":" .. v
  elseif ty == "boolean" then
    out[#out + 1] = v and "t" or "f"
  elseif ty == "table" then
    out[#out + 1] = "{"
    for k, x in pairs(v) do enc(k, out); enc(x, out) end
    out[#out + 1] = "}"
  else
    error("tipo non trasmissibile: " .. ty)
  end
end

function Codec.encode(t)
  local out = {}
  enc(t, out)
  return table.concat(out)
end

-- Legge un valore da s alla posizione i: ok, valore, posizione dopo.
local function dec(s, i, depth, st)
  st.items = st.items + 1
  if depth > Codec.MAX_DEPTH or st.items > Codec.MAX_ITEMS then return false end
  local c = s:sub(i, i)
  if c == "t" then return true, true, i + 1 end
  if c == "f" then return true, false, i + 1 end
  if c == "n" then
    local num, e = s:match("^(%-?[%d%.e%+%-]+);()", i + 1)
    local v = num and #num <= 24 and tonumber(num)
    if not v or v ~= v or v == math.huge or v == -math.huge then return false end
    return true, v, e
  end
  if c == "s" then
    local len, e = s:match("^(%d+):()", i + 1)
    len = len and #len <= 6 and tonumber(len)
    if not len or e + len - 1 > #s then return false end
    return true, s:sub(e, e + len - 1), e + len
  end
  if c == "{" then
    local t = {}
    i = i + 1
    while true do
      local ch = s:sub(i, i)
      if ch == "}" then return true, t, i + 1 end
      if ch ~= "n" and ch ~= "s" then return false end
      local ok, k, e = dec(s, i, depth + 1, st)
      if not ok then return false end
      local ok2, v, e2 = dec(s, e, depth + 1, st)
      if not ok2 then return false end
      t[k] = v
      i = e2
    end
  end
  return false
end

-- La tabella letta, o nil se il messaggio non è valido.
function Codec.decode(s)
  if type(s) ~= "string" or #s > Codec.MAX or s:sub(1, 1) ~= "{" then return nil end
  local ok, v, e = dec(s, 1, 1, {items = 0})
  if not ok or e ~= #s + 1 then return nil end
  return v
end

return Codec

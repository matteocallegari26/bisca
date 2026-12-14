-- Il multigiocatore vuole l'ultima versione uscita su GitHub. Qui si chiede
-- qual è, in un thread a parte (src/net/latest_thread.lua, che usa il modo
-- https di ogni sistema: src/net/https_*.lua), senza mandare
-- nessun dato di chi gioca.
--
-- state: "idle" (mai chiesto), "checking", "ok", "old" (ce n'è una più nuova:
-- niente multigiocatore) e "unknown" (GitHub non risponde, per esempio in rete
-- locale senza internet: si gioca, ma chi ospita accetta comunque solo la sua
-- stessa versione, vedi Rooms.VERSION). version: l'ultima uscita.
local VERSION = require("src.version")

local Latest = {state = "idle", REPO = "https://github.com/matteocallegari26/bisca",
  URL = "https://github.com/matteocallegari26/bisca/releases/latest"}

local GIVE_UP, FRESH = 8, 600     -- secondi: quanto si aspetta, quanto vale una risposta buona

-- < 0 se a è più vecchia di b, 0 se uguali, > 0 se più nuova.
function Latest.compare(a, b)
  local x, y = {}, {}
  for n in a:gmatch("%d+") do x[#x + 1] = tonumber(n) end
  for n in b:gmatch("%d+") do y[#y + 1] = tonumber(n) end
  for i = 1, math.max(#x, #y) do
    local d = (x[i] or 0) - (y[i] or 0)
    if d ~= 0 then return d end
  end
  return 0
end

-- GitHub, alla richiesta dell'ultima release, manda a ".../releases/tag/v1.2".
function Latest.fromLocation(url)
  return type(url) == "string" and url:match("/releases/tag/v?(%d[%d%.]*)$") or nil
end

function Latest.judge(latest, mine)
  if not latest then return "unknown" end
  return Latest.compare(mine, latest) < 0 and "old" or "ok"
end

local function now() return love.timer.getTime() end

-- Chiede qual è l'ultima, se non lo si è appena saputo.
function Latest.check()
  if Latest.state == "checking" or (Latest.state == "ok" and now() - Latest.at < FRESH) then return end
  Latest.state, Latest.at = "checking", now()
  Latest.answer = love.thread.newChannel()
  Latest.thread = love.thread.newThread("src/net/latest_thread.lua")
  Latest.thread:start(Latest.URL, Latest.answer)
end

-- Da chiamare a ogni fotogramma finché state è "checking".
function Latest.update()
  if Latest.state ~= "checking" or not Latest.thread then return end
  local url = Latest.answer:pop()
  if url == nil and not Latest.thread:getError() and now() - Latest.at < GIVE_UP then return end
  Latest.version = Latest.fromLocation(url)
  Latest.state, Latest.at, Latest.thread = Latest.judge(Latest.version, VERSION), now(), nil
  -- nel gioco (non nei test) lo si scrive: serve alle prove su emulatore e simulatore
  if G and G.mode then print(("Bisca: ultima versione %s (%s)"):format(Latest.version or "?", Latest.state)) end
end

return Latest

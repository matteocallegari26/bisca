-- Parsing degli argomenti da riga di comando.
-- Modalità: game (default), test, screenshot, smoke, icon, server.
-- Server del multigiocatore per internet: --server [porta].
-- Prova in rete con più copie del gioco: --netplay host:3 | join[:CODICE],
-- con --address host:porta per passare da un server (vedi tests/prova-rete.ps1).
-- Giro di screenshot: --lang xx la lingua, --only a,b le tappe, --size LxA la finestra.
-- --telefono: fa finta di essere su Android; --prefisso xx: salvataggi a parte.

local Args = {}

function Args.parse(list)
  local r = {mode = "game"}
  list = list or {}
  local i = 1
  while i <= #list do
    local a = list[i]
    local nxt = list[i + 1]
    local nxtIsValue = type(nxt) == "string" and nxt:sub(1, 2) ~= "--"
    if a == "--test" then
      r.mode = "test"
      if nxtIsValue then r.filter = nxt; i = i + 1 end
    elseif a == "--screenshot" then
      r.mode = "screenshot"
      if nxtIsValue then r.dir = nxt; i = i + 1 else r.dir = "shots" end
    elseif a == "--lang" then
      if nxtIsValue then r.lang = nxt; i = i + 1 end
    elseif a == "--only" then
      -- solo le tappe del giro il cui nome comincia così: --only 22,42
      if nxtIsValue then
        r.only = {}
        for n in nxt:gmatch("[^,]+") do r.only[#r.only + 1] = n end
        i = i + 1
      end
    elseif a == "--size" then
      if nxtIsValue then
        local w, h = nxt:match("^(%d+)x(%d+)$")
        r.w, r.h = tonumber(w), tonumber(h)
        i = i + 1
      end
    elseif a == "--netplay" then
      r.mode = "netplay"
      if nxtIsValue then r.role, r.arg = nxt:match("^(%a+):?(.*)$"); i = i + 1 end
    elseif a == "--address" then
      if nxtIsValue then r.address = nxt; i = i + 1 end
    elseif a == "--server" then
      r.mode = "server"
      local port = nxtIsValue and tonumber(nxt)
      if port and port >= 1 and port <= 65535 and port == math.floor(port) then r.port = port; i = i + 1 end
    elseif a == "--telefono" then
      r.phone = true
    elseif a == "--prefisso" then
      -- salvataggi separati: due copie sullo stesso PC (prova del trasferimento)
      if nxtIsValue then r.prefix = nxt; i = i + 1 end
    elseif a == "--smoke" then
      r.mode = "smoke"
    elseif a == "--make-icons" then
      -- icone delle app per telefono (PNG) in una cartella
      r.mode = "icons"
      if nxtIsValue then r.path = nxt; i = i + 1 end
    elseif a == "--make-icon" then
      r.mode = "icon"
      if nxtIsValue then r.path = nxt; i = i + 1 end
    end
    i = i + 1
  end
  return r
end

return Args

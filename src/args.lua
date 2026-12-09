-- Parsing degli argomenti da riga di comando.
-- Modalità: game (default), test, screenshot, smoke, icon.
-- --lang xx sceglie la lingua del giro di screenshot.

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
    elseif a == "--smoke" then
      r.mode = "smoke"
    elseif a == "--make-icon" then
      r.mode = "icon"
      if nxtIsValue then r.path = nxt; i = i + 1 end
    end
    i = i + 1
  end
  return r
end

return Args

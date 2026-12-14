-- Avviso di aggiornamento: si mostra se GitHub ha una versione più nuova
-- di questa e chi gioca non l'ha saltata con "Salta".
local Latest = require("src.net.latest")

local Update = {}

function Update.shouldShow(latest, mine, skipped)
  if not latest or Latest.compare(mine, latest) >= 0 then return false end
  return skipped == nil or Latest.compare(skipped, latest) < 0
end

return Update

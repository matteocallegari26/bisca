-- Su che cosa gira il gioco: Windows, Android, iPhone... Sul PC si può far
-- finta di essere un telefono (--telefono) per provare tocco e schermate.
local Platform = {}

local forced = nil

function Platform.force(os) forced = os end

function Platform.os()
  if forced then return forced end
  return love.system and love.system.getOS() or "Windows"
end

function Platform.mobile()
  local os = Platform.os()
  return os == "Android" or os == "iOS"
end

return Platform

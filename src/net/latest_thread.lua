-- Chiede a un indirizzo https dove manda e mette la risposta nel canale
-- (false se non si sa). LÖVE 11 non ha https: lo fa il sistema, in modo
-- diverso su Windows (WinHTTP), Android (Java) e iPhone (Foundation).
local address, answer = ...
require("love.system")

local MODULES = {Windows = "src.net.https_windows", Android = "src.net.https_android", iOS = "src.net.https_ios"}

local ok, url = pcall(function()
  local name = MODULES[love.system.getOS()]
  return name and require(name)(address) or false
end)
answer:push(ok and url or false)

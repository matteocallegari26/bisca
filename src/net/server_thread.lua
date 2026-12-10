-- Thread del server di chi ospita in rete locale: gira per conto suo, così
-- spostare la finestra o caricare qualcosa non ferma la partita degli altri.
require("love.timer")
require("love.math")
local opts, inbox, outbox = ...
local ok, s = pcall(function() return require("src.net.server").new(opts) end)
if not ok then
  outbox:push({error = tostring(s)})
  return
end
outbox:push({port = s.port})
while inbox:pop() ~= "stop" do s:step(10) end
s:close()
outbox:push({closed = true})

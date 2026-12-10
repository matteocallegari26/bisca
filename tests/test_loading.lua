local T = require("tests.runner"); local Loading = require("src.ui.loading")
T.describe("caricamento", function()
T.it("lavora un poco per fotogramma e chiama onDone una volta sola alla fine", function()
  local made, finished = {}, 0
  local l = Loading.new(function(progress) for i = 1, 5 do made[i] = true; progress(i, 5) end end, function() finished = finished + 1 end)
  local now = 0; local function clock() now = now + 0.01; return now end
  l:update(1 / 60, clock); T.eq(#made, 2); T.eq(finished, 0); T.eq({l.i, l.n}, {2, 5})
  for _ = 1, 10 do l:update(1 / 60, clock) end
  T.eq(#made, 5); T.eq(finished, 1); T.eq(l.done, true)
end)
T.it("un errore nella costruzione non viene nascosto", function()
  local l = Loading.new(function() error("rotto") end, function() end)
  local ok, err = pcall(l.update, l, 0.1, function() return 0 end); T.eq(ok, false); T.ok(tostring(err):find("rotto", 1, true))
end)
end)

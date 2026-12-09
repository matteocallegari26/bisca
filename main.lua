-- Punto di ingresso di Bisca.
local Args = require("src.args")

local mode

function love.load(argv)
  local a = Args.parse(argv or {})
  mode = a.mode
  if a.mode == "test" then
    local T = require("tests.runner")
    local fails = T.run(a.filter)
    love.event.quit(fails > 0 and 1 or 0)
    return
  end
end

-- Icona del tasto GitHub: un ramo di codice (tre nodi uniti da linee), disegno
-- originale in pixel art. Il simbolo di GitHub non si ridisegna: accanto c'è
-- la scritta "GitHub".
local P = require("src.gfx.palette")
local Ink = require("src.gfx.ink")

local GithubArt = {SIZE = 10}

function GithubArt.icon()
  local K = require("src.gfx.sprites").RES
  local c = Ink.new(GithubArt.SIZE, GithubArt.SIZE, K)
  local m = c:mask()
  m:line({3, 2.4, 3, 7.6}, 1.1, 1.1, nil, true)          -- il ramo principale
  m:line({3, 6.4, 5.4, 6.0, 7, 4.2}, 1.1, 1.1)            -- il ramo che si stacca
  m:ell(3, 2.2, 1.5); m:ell(3, 7.8, 1.5); m:ell(7, 3.8, 1.5)
  c:fill(m, P.cream, {ol = 0.5, sh = 0.5, hl = 0.3})
  return c.data
end

return GithubArt

-- Schermata di caricamento: mentre le immagini si disegnano, un pezzo per
-- fotogramma, mostra il logo che si compone e una barra.
local P = require("src.gfx.palette")
local W = require("src.ui.widgets")
local I18n = require("src.i18n")

local Loading = {}
Loading.__index = Loading

local BUDGET = 0.014   -- secondi di lavoro per fotogramma

-- build(progress) è la funzione lunga; progress va chiamata dopo ogni pezzo.
function Loading.new(build, onDone)
  local self = setmetatable({i = 0, n = 1, shown = 0, onDone = onDone, done = false}, Loading)
  self.co = coroutine.create(function()
    build(function(i, n)
      self.i, self.n = i, n
      coroutine.yield()
    end)
  end)
  return self
end

-- Lavora al massimo BUDGET secondi. clock serve ai test.
function Loading:update(dt, clock)
  if self.done then return end
  clock = clock or love.timer.getTime
  local t0 = clock()
  repeat
    local ok, err = coroutine.resume(self.co)
    if not ok then error(err, 0) end
    if coroutine.status(self.co) == "dead" then
      self.done = true
      self.onDone()
      return
    end
  until clock() - t0 >= BUDGET
  self.shown = self.shown + (self.i / self.n - self.shown) * math.min(1, dt * 12)
end

function Loading:draw()
  local lg = love.graphics
  local letters = G.sprites and G.sprites.logoLetters or {}
  local x = 240 - 5 * 36 / 2
  for i = 1, 5 do
    local img = letters[i]
    if img then
      local w, h = img:getWidth() * 0.8, img:getHeight() * 0.8
      lg.setColor(1, 1, 1, 1)
      lg.draw(img, x + (i - 1) * 36 + 18, 104 + math.sin(G.display.time * 4 - i * 0.6) * 2, 0, 0.8, 0.8, w / 1.6, h / 1.6)
    end
  end
  local bx, by, bw, bh = 170, 156, 140, 8
  lg.setColor(P.ink); W.roundRect(bx, by, bw, bh)
  lg.setColor(P.panelLight); lg.rectangle("fill", bx + 1, by + 1, bw - 2, bh - 2)
  lg.setColor(P.gold); lg.rectangle("fill", bx + 1, by + 1, (bw - 2) * self.shown, bh - 2)
  lg.setColor(1, 1, 1, 0.35); lg.rectangle("fill", bx + 1, by + 1, (bw - 2) * self.shown, 1)
  W.text(I18n.t("loading"), 240, by + 14, {font = G.fonts.small, color = P.cream, align = "center"})
end

return Loading

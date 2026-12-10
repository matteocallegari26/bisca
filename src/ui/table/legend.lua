-- Scala dei semi nell'angolo del tavolo, dal più forte al più debole: segue
-- le regole del giro (Il Rovescio la ribalta). Aggiunge metodi alla scena Table.
local P = require("src.gfx.palette")
local W = require("src.ui.widgets")
local Layout = require("src.ui.table.layout")
local Cards = require("src.core.cards")
local I18n = require("src.i18n")

local ICON = 10

-- Punta di freccia verso destra, centrata in (x, y).
local function chevron(x, y, col)
  local lg = love.graphics
  lg.setColor(col)
  for i = -3, 3 do lg.rectangle("fill", x - 1.5 + (3 - math.abs(i)) * 0.5, y - 0.375 + i * 0.75, 1.5, 0.75) end
  lg.setColor(1, 1, 1, 1)
end

return function(Table)

function Table:drawLegend()
  local L, F, S = Layout.LEGEND, G.fonts, G.sprites
  local rules = self.run:rules()
  local lg = love.graphics
  W.panel(L.x, L.y, L.w, L.h, "dark")
  local title = I18n.t("table.suits")
  local k = math.min(1, (L.w - 8) / F.small:getWidth(title))
  lg.push()
  lg.translate(L.x + L.w / 2, L.y + 5 + (1 - k) * 4); lg.scale(k, k)
  W.text(title, 0, 0, {font = F.small, color = rules.reversedSuits and P.pinkLight or P.textDim, align = "center"})
  lg.pop()
  local step = (L.w - 8 - ICON) / 3
  local y = L.y + L.h - ICON - 5
  for i, s in ipairs(Cards.suitOrder(rules)) do
    local x = L.x + 4 + (i - 1) * step
    local img = S.suitBig[s]
    lg.setColor(1, 1, 1, 1)
    lg.draw(img, x, y, 0, ICON / img:getWidth(), ICON / img:getHeight())
    if i < 4 then chevron(x + (ICON + step) / 2, y + ICON / 2, P.gold) end
  end
end

-- true se il cursore è sulla leggenda (e mostra la spiegazione).
function Table:legendTooltip()
  local L, m = Layout.LEGEND, self.mouse
  if m.x < L.x or m.x > L.x + L.w or m.y < L.y or m.y > L.y + L.h then return false end
  W.tooltip(I18n.t("table.suitsHint"), m.x, m.y, {width = 150})
  return true
end

end

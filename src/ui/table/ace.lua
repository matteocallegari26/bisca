-- L'Asso di Denari: quando il giocatore lo tira, sopra le carte escono due
-- tasti, "Più bassa" e "Più alta", e la carta parte solo dopo la scelta. Sulla
-- presa un segno ricorda a tutti che cosa è stato scelto. Aggiunge metodi alla
-- scena Table.
local P = require("src.gfx.palette")
local W = require("src.ui.widgets")
local Cards = require("src.core.cards")
local Ease = require("src.gfx.tween").ease
local Sfx = require("src.audio.sfx")
local I18n = require("src.i18n")

local BW, BH, GAP, BY = 80, 20, 8, 170
local FLIP = 0.3      -- secondi per girare la carta coperta

-- Triangolo in su (più alta) o in giù (più bassa), centrato in (x, y).
local function arrow(x, y, high, s)
  local d = high and 1 or -1
  love.graphics.polygon("fill", x - 3 * s, y + 2 * s * d, x + 3 * s, y + 2 * s * d, x, y - 2.5 * s * d)
end

return function(Table)

  -- Tira la carta; l'Asso di Denari prima chiede.
  function Table:throwCard(v)
    if self.flow:waitingHuman() ~= "play" then return end
    if Cards.isChoice(v.card) then self:askAce(v) else self.flow:play(v.card.id) end
  end

  function Table:askAce(v)
    if self.choice then return end
    self.selected = v
    if self:humanHidden() then v.flip = 0 end       -- mano da una carta: adesso la scopre
    local buttons = {}
    for i, high in ipairs({false, true}) do
      buttons[i] = W.button{x = 268 + (i == 1 and -(BW + GAP / 2) or GAP / 2), y = BY, w = BW, h = BH,
        tkey = high and "table.aceHigh" or "table.aceLow", style = high and "primary" or "secondary",
        onClick = function() self:chooseAce(high) end}
    end
    self.choice = {card = v, buttons = buttons, t = 0}
    Sfx.play(v.flip and "joker" or "click")
  end

  function Table:chooseAce(high)
    local c = self.choice
    if not c then return end
    self.choice = nil
    self.flow:play(c.card.card.id, high)
  end

  -- Ci si può ripensare se ci sono altre carte da tirare.
  function Table:cancelAce()
    if not self.choice or #self.hand < 2 then return false end
    self.choice = nil
    return true
  end

  function Table:updateAce(dt, waiting)
    for _, v in ipairs(self.hand) do
      if v.flip then v.flip = math.min(1, v.flip + dt * self:speed() / FLIP) end
    end
    if self.choice and waiting ~= "play" then self.choice = nil end
    if not self.choice then return end
    self.choice.t = self.choice.t + dt
    W.updateButtons(self.choice.buttons, self.mouse.x, self.mouse.y)
  end

  function Table:drawAce()
    local c = self.choice
    if not c then return end
    local lg, F = love.graphics, G.fonts
    local k = Ease.backOut(math.min(1, c.t / 0.18))
    lg.push()
    lg.translate(268, BY + BH); lg.scale(k, k); lg.translate(-268, -(BY + BH))
    W.text(I18n.t("table.aceAsk"), 268, 156, {font = F.small, color = P.gold, align = "center",
      alpha = 0.87 + 0.13 * math.sin(self.t * 4)})
    W.drawButtons(c.buttons)
    lg.pop()
  end

  -- Segno sulla carta della presa: freccia in su se è la più alta, in giù se è
  -- la più bassa.
  function Table:drawAceMark(tc)
    if tc.high == nil or not tc.drawX or tc.t < tc.dur then return end
    local lg = love.graphics
    local a = tc.slide and tc.slide.t > 0 and 1 - math.min(1, tc.slide.t / tc.slide.dur) or 1
    local k = Ease.backOut(math.min(1, (tc.t - tc.dur) / 0.2))
    local x, y = tc.drawX, tc.drawY - 26
    local col = tc.high and P.gold or P.blue
    lg.setColor(P.ink[1], P.ink[2], P.ink[3], a); lg.circle("fill", x, y, 8 * k)
    lg.setColor(col[1], col[2], col[3], a); lg.circle("fill", x, y, 6.75 * k)
    lg.setColor(P.ink[1], P.ink[2], P.ink[3], a); arrow(x, y, tc.high, 1.15 * k)
    lg.setColor(1, 1, 1, 1)
  end

  -- Scritta sotto la carta quando arriva al centro (sopra ci sono i nomi).
  function Table:popAce(tc)
    if tc.high == nil or not G.fx then return end
    G.fx:popText(I18n.t(tc.high and "table.aceHigh" or "table.aceLow"), tc.tx, tc.ty + 42,
      tc.high and P.gold or P.cream, {big = false, dur = 1.1 / self:speed()})
  end
end

-- Disposizione del tavolo (spec 12.1) in coordinate logiche 480x270.
local Layout = {}

Layout.LEFT_PANEL = {x = 0, y = 0, w = 104, h = 270}
Layout.JOKER_COL = {x = 432, y = 0, w = 48, h = 270}
Layout.CENTER_X = 268
Layout.DECK = {x = 268, y = 112}
Layout.INFO = {x = 372, y = 204, w = 58, h = 60}   -- previsione/prese del giocatore
Layout.LEGEND = {x = 106, y = 204, w = 62, h = 29}            -- scala dei semi, speculare a INFO

-- Posti dei bot su un arco: il primo a destra, poi in alto da destra a
-- sinistra, l'ultimo a sinistra (senso antiorario visto dall'alto).
function Layout.seats(nBots)
  local s = {}
  local a0, a1 = math.rad(-4), math.rad(184)
  for i = 1, nBots do
    local t = nBots == 1 and 0.5 or (i - 1) / (nBots - 1)
    local a = a0 + (a1 - a0) * t
    s[i + 1] = {x = math.floor(268 + 132 * math.cos(a) + 0.5), y = math.floor(134 - 112 * math.sin(a) + 0.5)}
  end
  return s
end

-- Centri delle carte in mano, a ventaglio leggero.
function Layout.hand(n)
  local list = {}
  local mid = (n + 1) / 2
  for i = 1, n do
    local d = i - mid
    list[i] = {x = 268 + d * 38, y = 232 + d * d * 1.2, r = d * 0.06}
  end
  return list
end

-- Posto della carta giocata per order-esima nella presa: fila al centro,
-- più fitta con più giocatori.
function Layout.trickSlot(nPlayers, order)
  local step = math.min(36, 140 / math.max(1, nPlayers - 1))
  local x = 268 + (order - (nPlayers + 1) / 2) * step
  return {x = math.floor(x + 0.5), y = 112, r = ((order * 37) % 7 - 3) * 0.02}
end

-- Centro dello slot i (1..5) della colonna dei jolly.
function Layout.jokerSlot(i)
  return {x = Layout.JOKER_COL.x + 24, y = 29 + (i - 1) * 50}
end

return Layout

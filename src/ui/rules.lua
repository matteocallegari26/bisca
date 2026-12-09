-- Regole del gioco in 4 pagine illustrate.
local P = require("src.gfx.palette")
local W = require("src.ui.widgets")
local Scenes = require("src.ui.scenes")
local Cards = require("src.core.cards")

local Rules = {}

local PX, PY, PW, PH = 30, 16, 420, 238
local BODY_X, BODY_W = PX + 16, PW - 32

local PAGES = {
  {title = "SCOPO DEL GIOCO", body = {
    "A ogni mano tutti ricevono lo stesso numero di carte. Prima di giocare ognuno dichiara quante prese farà, da 0 al numero di carte in mano.",
    "In ogni presa ognuno gioca una carta: vince la più forte e chi vince apre la presa successiva. Non c'è l'obbligo di rispondere al seme.",
    "Un giro ha 5 mani, con 5, 4, 3, 2 e 1 carta. Il mazziere ruota a ogni mano e il primo a parlare è chi gli sta dopo.",
    "Se a fine mano le tue prese non sono quelle previste perdi una vita per ogni presa di differenza: +N SORSI! Parti con 5 vite (massimo 9). A 0 vite la partita finisce.",
  }},
  {title = "FORZA DELLE CARTE", table = true, body = {
    "Il seme conta più del valore: ogni carta di un seme più alto batte tutte quelle dei semi più bassi.",
  }, foot = {
    "C = Cavallo, F = Fante, R = Re. Il 2 di Spade batte il 7 di Bastoni; il Re di Denari batte tutto.",
  }},
  {title = "LA MANO DA UNA CARTA", body = {
    "L'ultima mano del giro si gioca con una carta sola, tenuta \"sulla fronte\": tu non vedi la tua carta, ma vedi quelle dei bot sopra le loro teste.",
    "Anche i bot vedono la tua carta e quelle degli altri, ma non la propria.",
    "Fai la previsione guardando le carte degli altri: quante sono più forti della tua? Poi le carte si scoprono una alla volta, in ordine di gioco.",
  }},
  {title = "PUNTI, MONETE, JOLLY E BOSS", body = {
    "Se centri la previsione fai punti: fiches × molt. Fiches = 10 + valore delle carte catturate (Asso 1 ... Re 10). Molt = 1 + prese previste.",
    "I jolly aggiungono fiches e molt: si attivano da sinistra a destra, quindi l'ordine conta. Nel negozio puoi trascinarli.",
    "A fine giro guadagni monete: 3 di base, +1 per ogni mano centrata, interessi (+1 ogni 5 monete, max +5) e +3 dopo un boss.",
    "Ogni 3 giri arriva un boss che cambia una regola. Superarlo aggiunge un bot al tavolo (fino a 7).",
  }},
}

function Rules:enter(params)
  self.page = (params and params.page) or 1
  self.buttons = {
    W.button{x = PX + 14, y = PY + PH - 24, w = 24, h = 16, label = "<", style = "secondary",
             onClick = function() self.page = math.max(1, self.page - 1) end},
    W.button{x = PX + PW - 38, y = PY + PH - 24, w = 24, h = 16, label = ">", style = "secondary",
             onClick = function() self.page = math.min(#PAGES, self.page + 1) end},
    W.button{x = 200, y = PY + PH - 24, w = 80, h = 16, label = "Indietro", style = "primary",
             onClick = function() Scenes.pop() end},
  }
end

local function paragraphs(list, y, font)
  local lh = font:getHeight() + 1
  for _, text in ipairs(list) do
    local _, lines = font:getWrap(text, BODY_W)
    W.text(text, BODY_X, y, {font = font, color = P.text, width = BODY_W})
    y = y + #lines * lh + 5
  end
  return y
end

local RANK_LABEL = {"1", "2", "3", "4", "5", "6", "7", "C", "F", "R"}

local function suitTable(y)
  local F = G.fonts
  local S = G.sprites
  for s = 1, 4 do
    local ry = y + (s - 1) * 22
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(S.suit[s], BODY_X, ry + 1, 0, 2, 2)
    W.text(Cards.SUIT_NAMES[s], BODY_X + 20, W.textY(F.small, ry, 16), {font = F.small, color = P.suit[s].light})
    for r = 1, 10 do
      local tx = BODY_X + 72 + (r - 1) * 25
      love.graphics.setColor(P.ink)
      W.roundRect(tx, ry, 22, 16)
      love.graphics.setColor(P.cream)
      love.graphics.rectangle("fill", tx + 1, ry + 1, 20, 14)
      W.text(RANK_LABEL[r], tx + 11, W.textY(F.small, ry, 16), {font = F.small, color = P.suit[s].dark,
        align = "center", shadow = false})
    end
    W.text(string.format("%d-%d", (s - 1) * 10, (s - 1) * 10 + 9), BODY_X + 72 + 250 + 6,
      W.textY(F.small, ry, 16), {font = F.small, color = P.textDim})
  end
  W.text("più debole", BODY_X + 330, y - 11, {font = F.small, color = P.textDim})
  W.text("più forte", BODY_X + 330, y + 4 * 22 - 2, {font = F.small, color = P.gold})
  return y + 4 * 22 + 8
end

function Rules:draw()
  local F = G.fonts
  local page = PAGES[self.page]
  W.dim(0.55)
  W.panel(PX, PY, PW, PH, "dark")
  W.text(page.title, 240, PY + 8, {font = F.big, color = P.gold, align = "center"})
  local y = paragraphs(page.body, PY + 30, F.small)
  if page.table then
    y = suitTable(y + 10)
    paragraphs(page.foot, y, F.small)
  end
  W.text(self.page .. "/" .. #PAGES, PX + PW - 46, W.textY(F.small, PY + PH - 24, 16), {font = F.small,
    color = P.textDim, align = "right"})
  self.buttons[1].enabled = self.page > 1
  self.buttons[2].enabled = self.page < #PAGES
  W.drawButtons(self.buttons)
end

function Rules:pointer(x, y) W.updateButtons(self.buttons, x, y) end
function Rules:press(x, y) W.pressButtons(self.buttons, x, y) end
function Rules:key(k)
  if k == "escape" then Scenes.pop()
  elseif k == "left" then self.page = math.max(1, self.page - 1)
  elseif k == "right" then self.page = math.min(#PAGES, self.page + 1) end
end

return Rules

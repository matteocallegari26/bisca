-- Schermata del titolo.
local P = require("src.gfx.palette")
local W = require("src.ui.widgets")
local Scenes = require("src.ui.scenes")
local Save = require("src.save")
local Run = require("src.core.run")
local Record = require("src.core.record")
local Fmt = require("src.core.fmt")

local Title = {}

-- C'è una partita salvata valida? (il salvataggio può contenere la partita
-- direttamente oppure sotto la chiave "run").
function Title.hasSavedRun()
  local t = Save.read("run")
  if type(t) ~= "table" then return false end
  return Run.deserialize(t.run or t) ~= nil
end

function Title.loadRecord()
  local rec = Save.read("record")
  local d = Record.default()
  if type(rec) ~= "table" then return d end
  for k, v in pairs(d) do
    if type(rec[k]) ~= "number" or rec[k] < 0 then rec[k] = v end
  end
  return rec
end

function Title:enter()
  if G.display then G.display.setTheme("title") end
  self.t = 0
  self.showRecord = false
  self.canContinue = Title.hasSavedRun()
  local bx, bw, bh, y = 190, 100, 16, 104
  local function add(label, style, fn, visible)
    local b = W.button{x = bx, y = y, w = bw, h = bh, label = label, style = style, onClick = fn, visible = visible}
    if visible ~= false then y = y + 20 end
    return b
  end
  self.buttons = {
    add("Gioca", "primary", function() if G.startGame then G.startGame(false) end end),
    add("Continua", "secondary", function() if G.startGame then G.startGame(true) end end, self.canContinue),
    add("Regole", "secondary", function() Scenes.push("rules") end),
    add("Opzioni", "secondary", function() Scenes.push("options") end),
    add("Record", "secondary", function() self:openRecord() end),
    add("Esci", "danger", function() love.event.quit() end),
  }
  self.recordButtons = {
    W.button{x = 205, y = 192, w = 70, h = 14, label = "Chiudi", style = "secondary",
             onClick = function() self.showRecord = false end},
  }
end

function Title:openRecord()
  self.record = Title.loadRecord()
  self.showRecord = true
end

function Title:update(dt)
  self.t = self.t + dt
end

local DECO_LEFT = {{id = 40, a = -0.35, dx = -18}, {id = 30, a = -0.12, dx = 0}, {id = 19, a = 0.12, dx = 18}}
local DECO_RIGHT = {{id = 28, a = -0.12, dx = -18}, {id = 9, a = 0.1, dx = 0}, {id = 1, a = 0.32, dx = 18}}

local function fan(list, cx, cy, t, phase)
  local S = G.sprites
  for i, c in ipairs(list) do
    local bob = math.sin(t * 1.6 + i + phase) * 2
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(S.card[c.id], cx + c.dx, cy + bob, c.a + math.sin(t + i) * 0.03, 1, 1, 17, 26)
  end
end

function Title:draw(isTop)
  local lg = love.graphics
  local S = G.sprites
  local F = G.fonts
  fan(DECO_LEFT, 78, 160, self.t, 0)
  fan(DECO_RIGHT, 402, 160, self.t, 2)
  local lw, lh = S.logo:getWidth() * 2, S.logo:getHeight() * 2
  lg.setColor(1, 1, 1, 1)
  lg.draw(S.logo, 240 - lw / 2, 18 + math.floor(math.sin(self.t * 2) * 3 + 0.5), 0, 2, 2)
  W.text("previsioni, prese e sorsi", 240, 18 + lh + 6, {font = F.small, color = P.cream, align = "center"})
  W.drawButtons(self.buttons)
  W.text("v1.0", 474, 258, {font = F.small, color = P.textDim, align = "right"})
  if self.showRecord then
    W.dim(0.6)
    W.panel(140, 62, 200, 152, "gold")
    W.text("RECORD", 240, 70, {font = F.big, color = P.gold, align = "center"})
    local rec = self.record or Record.default()
    local rows = {
      {"Punteggio migliore", Fmt.int(rec.bestScore)},
      {"Giro più lontano", Fmt.int(rec.bestGiro)},
      {"Partite giocate", Fmt.int(rec.runs)},
      {"Sorsi totali", Fmt.int(rec.sorsi)},
    }
    for i, r in ipairs(rows) do
      local y = 96 + (i - 1) * 22
      W.text(r[1], 156, y, {font = F.small, color = P.textDim})
      W.text(r[2], 324, y - 3, {font = F.big, color = P.white, align = "right"})
    end
    W.drawButtons(self.recordButtons)
  end
end

function Title:pointer(x, y)
  if self.showRecord then W.updateButtons(self.recordButtons, x, y) else W.updateButtons(self.buttons, x, y) end
end

function Title:press(x, y)
  if self.showRecord then W.pressButtons(self.recordButtons, x, y) else W.pressButtons(self.buttons, x, y) end
end

function Title:key(k)
  if k == "escape" and self.showRecord then self.showRecord = false end
end

return Title

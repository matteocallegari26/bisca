-- Schermata del titolo.
local P = require("src.gfx.palette")
local W = require("src.ui.widgets")
local VERSION = require("src.version")
local Scenes = require("src.ui.scenes")
local Save = require("src.save")
local Run = require("src.core.run")
local Record = require("src.core.record")
local Fmt = require("src.core.fmt")
local I18n = require("src.i18n")
local Language = require("src.ui.language")
local Latest = require("src.net.latest")
local Update = require("src.net.update")
local Settings = require("src.settings")
local Platform = require("src.platform")

local Title = {}

-- C'è una partita salvata valida? (il salvataggio può contenere la partita
-- direttamente oppure sotto la chiave "run").
function Title.hasSavedRun()
  local t = Save.read("run")
  if t == nil then return false end
  local ok = type(t) == "table" and Run.deserialize(t.run or t) ~= nil
  if not ok then Save.remove("run") end   -- salvataggio rovinato: via
  return ok
end

function Title.loadRecord()
  return Record.sanitize(Save.read("record"))
end

function Title:enter()
  if G.display then G.display.setTheme("title") end
  self.t = 0
  -- pulviscolo dorato che sale lento
  self.motes = {}
  local rng = love.math.newRandomGenerator(7)
  for i = 1, 36 do
    self.motes[i] = {x = rng:random() * 480, y = rng:random() * 270, v = 4 + rng:random() * 8,
      ph = rng:random() * 6.28, s = rng:random() < 0.25 and 1 or 0.5, gold = rng:random() < 0.6}
  end
  self.showRecord = false
  self.confirmNew = false
  self.canContinue = Title.hasSavedRun()
  -- una volta per avvio si chiede a GitHub se c'è una versione nuova (non nei test)
  if G.mode == "game" and not G.updateChecked then G.updateChecked = true; Latest.check() end
  local function newGame() if G.startGame then G.startGame(false) end end
  -- con la partita da continuare i pulsanti sono sette: si stringono un po'
  local step = self.canContinue and 19 or 21
  local bx, bw, bh, y = 184, 112, 16, 104
  local function add(tkey, style, fn, visible)
    local b = W.button{x = bx, y = y, w = bw, h = bh, tkey = tkey, style = style, onClick = fn, visible = visible}
    if visible ~= false then y = y + step end
    return b
  end
  self.buttons = {
    -- contro i bot: con una partita salvata chiede conferma prima di cancellarla
    add("title.play", "primary", function()
      if self.canContinue then self.confirmNew = true else newGame() end
    end),
    add("title.continue", "secondary", function()
      -- se il salvataggio non regge, Continua sparisce
      if G.startGame and G.startGame(true) == false then self:enter() end
    end, self.canContinue),
    add("title.online", "primary", function() Scenes.go("online") end),
    add("common.rules", "secondary", function() Scenes.push("rules") end),
    add("common.options", "secondary", function() Scenes.push("options", {fromTitle = true}) end),
    add("title.record", "secondary", function() self:openRecord() end),
    -- su iPhone le app non si chiudono da sole (regola di Apple)
    add("title.quit", "danger", function() love.event.quit() end, Platform.os() ~= "iOS"),
  }
  -- in basso a destra: bandiera e sigla della lingua, apre la scelta
  self.langButton = W.button{x = 436, y = 250, w = 38, h = 14, style = "ghost",
    labelFn = function() return "    " .. I18n.current:upper() end,
    onClick = function() Scenes.push("language") end}
  -- in basso a sinistra, accanto alla versione: apre la pagina del gioco su GitHub
  self.githubButton = W.button{x = 26, y = 250, w = 50, h = 14, style = "ghost",
    labelFn = function() return "    GitHub" end,
    onClick = function() love.system.openURL(Latest.REPO) end}
  self.recordButtons = {
    W.button{x = 205, y = 192, w = 70, h = 14, tkey = "title.close", style = "secondary",
             onClick = function() self.showRecord = false end},
  }
  self.confirmButtons = {
    W.button{x = 146, y = 150, w = 90, h = 16, tkey = "title.newGameYes", style = "danger",
             onClick = function() self.confirmNew = false; newGame() end},
    W.button{x = 244, y = 150, w = 90, h = 16, tkey = "common.no", style = "secondary",
             onClick = function() self.confirmNew = false end},
  }
end

-- Pulsanti che ricevono l'input in questo momento.
function Title:activeButtons()
  if self.confirmNew then return self.confirmButtons end
  if self.showRecord then return self.recordButtons end
  local list = {}
  for i, b in ipairs(self.buttons) do list[i] = b end
  list[#list + 1] = self.langButton
  list[#list + 1] = self.githubButton
  return list
end

-- Tornando al titolo (per esempio dopo un trasferimento dei dati) Continua
-- segue i salvataggi; l'animazione d'entrata non riparte.
function Title:resume()
  if Title.hasSavedRun() ~= self.canContinue then
    local t = self.t
    self:enter()
    self.t = t
  end
end

function Title:openRecord()
  self.record = Title.loadRecord()
  self.showRecord = true
end

function Title:update(dt)
  self.t = self.t + dt
  for _, m in ipairs(self.motes) do
    m.y = m.y - m.v * dt
    if m.y < -4 then m.y = 274; m.x = (m.x + 137) % 480 end
  end
  -- avviso di aggiornamento: al massimo una volta per avvio
  Latest.update()
  if not G.updateShown and Latest.state ~= "checking"
     and Update.shouldShow(Latest.version, VERSION, Settings.get("skipVersion")) then
    G.updateShown = true
    Scenes.push("update", {version = Latest.version})
  end
end

local Ease = require("src.gfx.tween").ease

-- Avanzamento 0..1 di un'animazione d'ingresso che parte dopo delay.
local function intro(t, delay, dur)
  return math.max(0, math.min(1, (t - delay) / dur))
end

-- Logo: lettere che cadono una a una, poi ondeggiano; il riflesso le attraversa.
function Title:drawLogo()
  local lg = love.graphics
  local L = G.sprites.logoLetters
  local gap = -3
  local total = 0
  for i, img in ipairs(L) do total = total + img:getWidth() + (i > 1 and gap or 0) end
  local x = 240 - total / 2
  for i, img in ipairs(L) do
    local w, h = img:getWidth(), img:getHeight()
    local k = intro(self.t, 0.1 + i * 0.09, 0.55)
    local drop = (1 - Ease.backOut(k)) * -90
    local bob = math.sin(self.t * 2.2 - i * 0.7) * 2.5
    local rot = math.sin(self.t * 1.7 - i * 0.9) * 0.035
    local cx, cy = x + w / 2, 18 + h / 2 + bob + drop
    local snap = G.display.snap
    lg.setColor(0.05, 0.04, 0.08, 0.9 * k)
    lg.draw(img, snap(cx + 4), snap(cy + 5), rot, 1, 1, w / 2, h / 2)
    lg.setColor(1, 1, 1, k)
    G.display.withShine(function()
      lg.draw(img, snap(cx), snap(cy), rot, 1, 1, w / 2, h / 2)
    end, 0.9, -i * 0.12)
    x = x + w + gap
  end
  lg.setColor(1, 1, 1, 1)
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
  for _, m in ipairs(self.motes) do
    local a = 0.25 + 0.2 * math.sin(self.t * 2 + m.ph)
    local c = m.gold and P.gold or P.cream
    lg.setColor(c[1], c[2], c[3], a)
    lg.rectangle("fill", math.floor((m.x + math.sin(self.t * 0.8 + m.ph) * 6) * 2) / 2, math.floor(m.y * 2) / 2, m.s, m.s)
  end
  lg.setColor(1, 1, 1, 1)
  self:drawLogo()
  local lh = S.logoLetters[1]:getHeight()
  W.text(I18n.t("title.tagline"), 240, 27 + lh, {font = F.small, color = P.cream, align = "center",
    alpha = intro(self.t, 0.7, 0.4)})
  local n = 0
  for _, b in ipairs(self.buttons) do
    if b.visible ~= false then
      n = n + 1
      local k = Ease.backOut(intro(self.t, 0.45 + n * 0.06, 0.35))
      if k > 0 then
        lg.push()
        lg.translate(b.x + b.w / 2, b.y + b.h / 2); lg.scale(k, k); lg.translate(-b.x - b.w / 2, -b.y - b.h / 2)
        W.drawButton(b)
        lg.pop()
      end
    end
  end
  W.text("v" .. VERSION, 6, 258, {font = F.small, color = P.textDim})
  -- lingua: compare con i pulsanti
  local lb = self.langButton
  local kl = intro(self.t, 0.9, 0.3)
  if kl > 0 then
    lg.push()
    lg.translate(lb.x + lb.w / 2, lb.y + lb.h / 2); lg.scale(kl, kl); lg.translate(-lb.x - lb.w / 2, -lb.y - lb.h / 2)
    W.drawButton(lb)
    Language.flagOn(lb, I18n.current, 5, 12, 8)
    lg.pop()
  end
  -- GitHub: compare insieme alla lingua, icona a sinistra della scritta
  local gb = self.githubButton
  if kl > 0 then
    lg.push()
    lg.translate(gb.x + gb.w / 2, gb.y + gb.h / 2); lg.scale(kl, kl); lg.translate(-gb.x - gb.w / 2, -gb.y - gb.h / 2)
    W.drawButton(gb)
    lg.setColor(1, 1, 1, 1)
    lg.draw(S.github, gb.x + 5, gb.y + 2 - (gb.hk or 0))
    lg.pop()
  end
  if self.showRecord then
    W.dim(0.6)
    W.panel(140, 62, 200, 152, "gold")
    W.text(I18n.t("title.recordTitle"), 240, 70, {font = F.big, color = P.gold, align = "center"})
    local rec = self.record or Record.default()
    local rows = {
      {I18n.t("title.bestScore"), Fmt.int(rec.bestScore)},
      {I18n.t("title.bestGiro"), Fmt.int(rec.bestGiro)},
      {I18n.t("title.runs"), Fmt.int(rec.runs)},
      {I18n.t("title.sorsi"), Fmt.int(rec.sorsi)},
    }
    for i, r in ipairs(rows) do
      local y = 96 + (i - 1) * 22
      W.text(r[1], 156, y, {font = F.small, color = P.textDim})
      W.text(r[2], 324, y - 3, {font = F.big, color = P.white, align = "right"})
    end
    W.drawButtons(self.recordButtons)
  end
  if self.confirmNew then
    W.dim(0.6)
    W.panel(140, 100, 200, 76, "boss")
    W.text(I18n.t("title.newGameQ"), 240, 110, {font = F.small, color = P.white, align = "center"})
    W.text(I18n.t("title.newGameLost"), 240, 124, {font = F.small, color = P.textDim, align = "center"})
    W.drawButtons(self.confirmButtons)
  end
end

function Title:pointer(x, y)
  W.updateButtons(self:activeButtons(), x, y)
end

function Title:press(x, y)
  W.pressButtons(self:activeButtons(), x, y)
end

function Title:key(k)
  if k ~= "escape" then return end
  if self.confirmNew then self.confirmNew = false elseif self.showRecord then self.showRecord = false end
end

return Title

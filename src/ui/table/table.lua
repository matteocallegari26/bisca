-- Scena del tavolo: disegna la partita e trasforma gli eventi del Flow in
-- animazioni. Ogni evento chiama done() quando la scena è pronta al successivo.
local P = require("src.gfx.palette")
local W = require("src.ui.widgets")
local Scenes = require("src.ui.scenes")
local Layout = require("src.ui.table.layout")
local Flow = require("src.flow.flow")
local Fmt = require("src.core.fmt")
local Config = require("src.core.config")
local Cards = require("src.core.cards")
local Jokers = require("src.core.jokers")
local JokerInfo = require("src.ui.joker_info")
local I18n = require("src.i18n")
local Bosses = require("src.core.bosses")
local Sfx = require("src.audio.sfx")
local Ease = require("src.gfx.tween").ease

local Table = {}

local HALF_W, HALF_H = 17, 26
local BACK_SCALE = 0.3
local FRONT_SCALE = 0.6     -- carte dei bot scoperte nella mano da una carta

local snap = require("src.gfx.display").snap
local function clamp01(v) return math.max(0, math.min(1, v)) end

---------------------------------------------------------------- stato

function Table:speed()
  return self.speedOverride or (G.settings and G.settings.get("speed")) or 1
end

-- Timer della scena: chiama fn dopo t secondi (già divisi per la velocità).
function Table:after(t, fn)
  self.timers[#self.timers + 1] = {t = t, fn = fn}
end

function Table:enter(params)
  self.run = params.run
  -- G.autoplay (solo per il tour) fa giocare da solo anche i giri dopo il negozio
  self.speedOverride = params.speed or (G.autoplay and G.autoplay.speed)
  self.autoHuman = params.autoHuman or (G.autoplay ~= nil)
  self.t = 0
  self.timers = {}
  self.mouse = {x = -100, y = -100}
  self.chips, self.mult = 0, 0
  self.girosCompleted = 0
  self:resetEndMano()
  local info = Layout.INFO
  self.buttons = {
    W.button{x = 12, y = 246, w = 80, h = 14, tkey = "table.pause", style = "ghost", onClick = function() self:openPause() end},
  }
  self.playButton = W.button{x = info.x, y = info.y + 42, w = info.w, h = 16, tkey = "table.play", style = "primary",
    visible = false, onClick = function() self:playSelected() end}
  self.ripButtons = {
    W.button{x = info.x, y = info.y - 16, w = 27, h = 13, label = "-1", style = "secondary", visible = false,
      onClick = function() self:ripensa(-1) end},
    W.button{x = info.x + 31, y = info.y - 16, w = 27, h = 13, label = "+1", style = "secondary", visible = false,
      onClick = function() self:ripensa(1) end},
  }
  self:resetMano(nil)
  self:newFlow()
end

function Table:newFlow()
  local scene = self
  if self.shown then self:syncShown() end
  self.flow = Flow.new(self.run, {
    onEvent = function(ev, done) scene:onEvent(ev, done) end,
    autoHuman = self.autoHuman,
    botDelay = function()
      local a, b = Config.botDelay[1], Config.botDelay[2]
      return (a + love.math.random() * (b - a)) / scene:speed()
    end,
  })
  G.display.setTheme(self.run:isBossGiro(self.run.giro + 1) and "boss" or "normal")
  self.flow:start()
end

function Table:resetMano(mano)
  self.mano = mano
  if mano then
    self.chips, self.mult = 0, 0   -- il conteggio della mano prima resta fino alla nuova distribuzione
    self:syncShown()
  end
  self:syncBots()
  self.flying = {}
  self.botCards = {}
  self.hand = {}        -- carte del giocatore: {card, arrived, x, y, r, lift, tilt}
  self.trick = {}       -- carte della presa in corso
  self.tokens = {}      -- gettoni delle previsioni
  self.bounce = {}      -- rimbalzo dei contatori delle prese
  self.revealed = {}    -- carte svelate dal Baro, per bot
  self.dealt = 0
  self.predictButtons = nil
  self.hovered = nil
  self.selected = nil
  self.autoPlayPending = false
  self.choice = nil     -- tasti dell'Asso di Denari (src/ui/table/ace.lua)
  self.pendingWinner = nil
end

-- Prese mostrate: quella in volo verso il vincitore non conta ancora.
function Table:shownTricks(p)
  local m = self.mano
  local n = m and m.tricksWon[p] or 0
  if self.pendingWinner == p then n = n - 1 end
  return math.max(0, n)
end

---------------------------------------------------------------- regole di visibilità

function Table:passive(name)
  return Jokers.passive(self.run.jokers, self.run:rules(), name)
end

-- La propria carta è coperta nella mano da una carta (salvo Lo Specchietto)
-- e, con Il Buio, finché non si è fatta la previsione.
function Table:humanHidden()
  local m = self.mano
  if not m then return false end
  if self.run:rules().blindPredict and m.predictions[1] == nil then return true end
  return m.handSize == 1 and not self:passive("specchietto")
end

function Table:canBaro()
  local m = self.mano
  if not m or (m.phase ~= "predict" and m.phase ~= "play") or self.autoHuman then return false end
  local inst = self:passive("baro")
  return inst ~= nil and inst.state.usedMano ~= m
end

function Table:canRipensamento()
  local m = self.mano
  if not m or m.phase ~= "play" or #m.trickLog < 1 or m.predictions[1] == nil or self.autoHuman then return false end
  local inst = self:passive("ripensamento")
  return inst ~= nil and not inst.state.used
end

---------------------------------------------------------------- posizioni

function Table:totalCards()
  local m = self.mano
  return m and m.handSize * m.nPlayers or 0
end

function Table:dealing()
  return self.dealt < self:totalCards() or #self.flying > 0
end

-- Posti della mano: durante la distribuzione si usa la misura piena,
-- poi il ventaglio si stringe sulle carte rimaste.
function Table:handSlots()
  local n = self:dealing() and self.mano.handSize or #self.hand
  return Layout.hand(math.max(1, n))
end

function Table:backPos(p, i)
  local s = Layout.seats(self:botCount())[p]
  local n = self.mano and self.mano.handSize or 5
  local x0 = s.x - ((n - 1) * 5) / 2
  return x0 + (i - 1) * 5, s.y + 33
end

-- Dove si mostra la carta scoperta di un bot (mano da una carta).
function Table:frontPos(p)
  local s = Layout.seats(self:botCount())[p]
  return s.x, s.y + 40
end

-- Dove si mostra la carta svelata dal Baro: verso il centro del tavolo.
function Table:revealPos(p)
  local s = Layout.seats(self:botCount())[p]
  local dx = s.x > 300 and -40 or 40
  return s.x + dx, s.y + 2
end

-- Chi siede al tavolo, come lo si vede: resta indietro rispetto alla partita
-- finché le animazioni non hanno tolto le vite. bots[p] per i posti 2..n.
function Table:syncBots()
  self.bots = {}
  for p = 2, self.run:nPlayers() do
    local b = self.run:botAt(p)
    if b then self.bots[p] = {who = b.who, lives = b.lives, matto = b.matto, name = self.run:botName(p)} end
  end
end

function Table:botCount()
  local n = 0
  while self.bots[n + 2] do n = n + 1 end
  return n
end

function Table:seatOut(p) return self.bots[p] ~= nil and self.bots[p].lives <= 0 end

-- Dove si vedono gli effetti di chi siede al posto p.
function Table:seatPos(p)
  if p == 1 then return 268, 178 end
  local s = Layout.seats(self:botCount())[p]
  return s.x, s.y
end

-- Dove vanno le carte vinte.
function Table:winnerPos(p)
  if p == 1 then
    local info = Layout.INFO
    return info.x + info.w / 2, info.y + 19
  end
  local s = Layout.seats(self:botCount())[p]
  return s.x, s.y
end

---------------------------------------------------------------- eventi

function Table:onEvent(ev, done)
  local mano = self.flow.mano
  if mano ~= self.mano and ev.type == "deal" then self:resetMano(mano) end
  local h = self["on_" .. ev.type]
  if h then h(self, ev, done) else done() end
end

function Table:on_deal(ev, done)
  local spd = self:speed()
  local fl = {card = ev.card, player = ev.player, t = 0, dur = 0.3 / spd,
              x0 = Layout.DECK.x, y0 = Layout.DECK.y - self.dealt * 0.1}
  self.dealt = self.dealt + 1
  if ev.player == 1 then
    local vis = {card = ev.card, arrived = false, lift = 0, tilt = 0, slot = #self.hand + 1}
    self.hand[#self.hand + 1] = vis
    fl.vis = vis
  else
    self.botCards[ev.player] = (self.botCards[ev.player] or 0) + 1
    fl.slot = self.botCards[ev.player]   -- posto prenotato; la carta compare all'arrivo
  end
  self.flying[#self.flying + 1] = fl
  Sfx.play("deal", 0.9 + love.math.random() * 0.2)
  self:after(0.12 / spd, done)
end

-- Con una carta sola si dice solo se si prende o no.
local TAKE = {[0] = "table.pass", [1] = "table.take"}

function Table:on_predict(ev, done)
  local spd = self:speed()
  local tok = {value = ev.value, pop = 0}
  self.tokens[ev.player] = tok
  if G.tween then G.tween:to(tok, 0.32 / spd, {pop = 1}, "backOut") else tok.pop = 1 end
  Sfx.play("click")
  if ev.player == 1 then self.predictButtons = nil end
  -- con una carta sola chi parla dice "prendo" o "non prendo" (non con La Nebbia)
  if self.mano.handSize == 1 and ev.player ~= 1 and not self.run:rules().hidePredictions and G.fx then
    local x, y = self:seatPos(ev.player)
    local txt = I18n.t(TAKE[ev.value])
    x = math.max(Layout.LEFT_PANEL.w + 4 + G.fonts.small:getWidth(txt) / 2, x)      -- fuori dal pannello a sinistra
    G.fx:popText(txt, x, math.max(14, y - 20), ev.value == 1 and P.gold or P.cream, {big = false, dur = 1.1 / spd})
  end
  self:after(0.25 / spd, done)
end

function Table:on_play(ev, done)
  local spd = self:speed()
  local m = self.mano
  local x0, y0, r0, s0, faceDown
  if ev.player == 1 then
    local idx
    for i, v in ipairs(self.hand) do if v.card.id == ev.card.id then idx = i end end
    -- in rete la propria carta può essere sconosciuta: si toglie l'ultima
    local v = table.remove(self.hand, idx or #self.hand)
    if v then x0, y0, r0, s0 = v.x or 268, (v.y or 232) - v.lift, v.r or 0, 1 else x0, y0, r0, s0 = 268, 232, 0, 1 end
    faceDown = self:humanHidden() and not (v and v.flip)
    if self.selected == v then self.selected = nil end
  else
    local n = self.botCards[ev.player] or 1
    if m.handSize == 1 then
      x0, y0 = self:frontPos(ev.player); s0 = FRONT_SCALE
    else
      x0, y0 = self:backPos(ev.player, n); s0 = BACK_SCALE
    end
    r0 = 0
    faceDown = m.handSize ~= 1 or self.flow.watching == true
    self.botCards[ev.player] = math.max(0, n - 1)
    if self.revealed[ev.player] and self.revealed[ev.player].id == ev.card.id then self.revealed[ev.player] = nil end
  end
  local slot = Layout.trickSlot(m.nPlayers, #self.trick + 1)
  local tc = {card = ev.card, player = ev.player, x0 = x0, y0 = y0, r0 = r0, s0 = s0,
              tx = slot.x, ty = slot.y, tr = slot.r, t = 0, dur = 0.25 / spd, faceDown = faceDown, high = ev.high}
  self.trick[#self.trick + 1] = tc
  Sfx.play("play", 0.95 + love.math.random() * 0.1)
  self:after(tc.dur + (faceDown and 0.05 / spd or 0) + (ev.high ~= nil and 0.35 / spd or 0), done)
  if ev.high ~= nil then self:after(tc.dur, function() self:popAce(tc) end) end
end

function Table:on_trick(ev, done)
  local spd = self:speed()
  local win
  for _, tc in ipairs(self.trick) do
    if tc.card.id == ev.winningCard.id then win = tc end
  end
  if win then win.flash = 0 end
  self.pendingWinner = ev.winner   -- il contatore sale quando arrivano le carte
  self:after(0.4 / spd, function()
    Sfx.play("trick")
    if win and G.fx then G.fx:burst(win.tx, win.ty, "spark", 12) end
    if ev.winner == 1 and G.fx then G.fx:shake(1.5, 0.15) end
    local wx, wy = self:winnerPos(ev.winner)
    for i, tc in ipairs(self.trick) do
      tc.slide = {t = -0.03 * (i - 1) / spd, dur = 0.3 / spd, x = wx, y = wy}
    end
    self:after(0.3 / spd + 0.03 * #self.trick / spd, function()
      self.trick = {}
      self.pendingWinner = nil
      local b = {v = 1}
      self.bounce[ev.winner] = b
      if G.tween then G.tween:to(b, 0.4 / spd, {v = 0}, "quadOut") else b.v = 0 end
      done()
    end)
  end)
end

---------------------------------------------------------------- azioni del giocatore

function Table:playSelected()
  if self.selected then self:throwCard(self.selected) end
end

function Table:clickHand(v)
  if self.flow:waitingHuman() ~= "play" then return end
  if self.selected == v then
    self:throwCard(v)
  else
    self.selected, self.choice = v, nil
    Sfx.play("click")
  end
end

function Table:useBaro(p)
  if not self:canBaro() then return false end
  local card = self.flow:useBaro(p)
  if not card then return false end
  self.revealed[p] = card
  Sfx.play("joker")
  local x, y = self:revealPos(p)
  if G.fx then G.fx:burst(x, y, "spark", 8) end
  return true
end

function Table:ripensa(delta)
  if not self:canRipensamento() then return end
  if self.flow:useRipensamento(delta) then
    local tok = self.tokens[1]
    if tok then
      tok.value = self.mano.predictions[1]
      tok.pop = 0.4
      if G.tween then G.tween:to(tok, 0.3, {pop = 1}, "backOut") else tok.pop = 1 end
    end
    Sfx.play("joker")
  end
end

---------------------------------------------------------------- aggiornamento

function Table:flightTarget(fl)
  if fl.player == 1 then
    local s = Layout.hand(self.mano.handSize)[fl.vis.slot]
    return s.x, s.y, s.r, 1
  end
  if self.mano.handSize == 1 then
    local x, y = self:frontPos(fl.player)
    return x, y, 0, FRONT_SCALE
  end
  local x, y = self:backPos(fl.player, fl.slot)
  return x, y, 0, BACK_SCALE
end

function Table:update(dt)
  self.t = self.t + dt
  -- timer della scena
  local i = 1
  while i <= #self.timers do
    local tm = self.timers[i]
    tm.t = tm.t - dt
    if tm.t <= 0 then table.remove(self.timers, i); tm.fn() else i = i + 1 end
  end
  -- carte in volo
  i = 1
  while i <= #self.flying do
    local fl = self.flying[i]
    fl.t = fl.t + dt
    if fl.t >= fl.dur then
      if fl.vis then
        local x, y, r = self:flightTarget(fl)
        fl.vis.arrived, fl.vis.x, fl.vis.y, fl.vis.r = true, x, y, r
      end
      table.remove(self.flying, i)
    else
      i = i + 1
    end
  end
  self:updateEndMano(dt)
  self:updateIntro(dt)
  for _, tc in ipairs(self.trick) do
    tc.t = tc.t + dt
    if tc.flash then tc.flash = tc.flash + dt * self:speed() end
    if tc.slide then tc.slide.t = tc.slide.t + dt end
  end
  self:updateHand(dt)
  self.flow:update(dt)

  local waiting = self.flow:waitingHuman()
  if waiting == "predict" and not self.predictButtons then self:buildPredictButtons() end
  if waiting ~= "predict" then self.predictButtons = nil end
  -- con una sola carta non c'è nulla da scegliere: si gioca da sola
  if waiting == "play" and #self.hand == 1 and not self.autoPlayPending and not self.choice then
    self.autoPlayPending = true
    self:after(0.35 / self:speed(), function()
      self.autoPlayPending = false
      if self.hand[1] then self:throwCard(self.hand[1]) end
    end)
  end
  self.playButton.visible = waiting == "play" and #self.hand > 1
  self.playButton.enabled = self.selected ~= nil and not self.choice
  self:updateAce(dt, waiting)
  local rip = self:canRipensamento()
  local pred = self.mano and self.mano.predictions[1]
  self.ripButtons[1].visible, self.ripButtons[2].visible = rip, rip
  self.ripButtons[1].enabled = rip and pred ~= nil and pred > 0
  self.ripButtons[2].enabled = rip and pred ~= nil and pred < self.mano.handSize

  local mx, my = self.mouse.x, self.mouse.y
  if self.predictButtons then W.updateButtons(self.predictButtons, mx, my) end
  W.updateButtons(self.buttons, mx, my)
  W.updateButtons({self.playButton}, mx, my)
  W.updateButtons(self.ripButtons, mx, my)

  if self.flow.finished == "giroEnd" then
    self.flow.finished = "handled"
    self.girosCompleted = self.girosCompleted + 1
    Scenes.go("giroEnd", {run = self.run, breakdown = self.flow.lastBreakdown})
  elseif self.flow.finished == "gameOver" then
    self.flow.finished = "handled"
    Scenes.go("gameOver", {run = self.run})
  end
end

-- Posizione, ondeggio, sollevamento e inclinazione verso il cursore.
function Table:updateHand(dt)
  if not self.mano then return end
  local slots = self:handSlots()
  local hov
  for idx = #self.hand, 1, -1 do
    local v = self.hand[idx]
    if v.arrived and not hov and v.x and math.abs(self.mouse.x - v.x) <= HALF_W
       and math.abs(self.mouse.y - (v.y - v.lift)) <= HALF_H then
      hov = v
    end
  end
  if hov ~= self.hovered then
    if hov then Sfx.play("hover") end
    self.hovered = hov
  end
  local k = math.min(1, dt * 14)
  local kp = math.min(1, dt * 10)
  for idx, v in ipairs(self.hand) do
    local s = slots[idx]
    if v.arrived and s then
      v.x = v.x + (s.x - v.x) * kp
      v.y = v.y + (s.y - v.y) * kp
      v.r = v.r + (s.r - v.r) * kp
    end
    local tl, tt = 0, 0
    if v == self.selected then tl = 12 end
    if v == hov then
      tl = math.max(tl, 6)
      tt = math.max(-1, math.min(1, (self.mouse.x - (v.x or 0)) / HALF_W)) * 0.12
    end
    v.lift = v.lift + (tl - v.lift) * k
    v.tilt = v.tilt + (tt - v.tilt) * k
  end
end

---------------------------------------------------------------- previsione

function Table:buildPredictButtons()
  local m = self.mano
  local legal, allowed = {}, m:legalPredictions(1)
  for _, v in ipairs(allowed) do legal[v] = true end
  local n, one = m.handSize, m.handSize == 1
  local bw, gap = one and 86 or 20, one and 6 or 4
  local total = (n + 1) * bw + n * gap
  local x0 = math.floor(268 - total / 2)
  self.predictButtons = {}
  local banned
  for v = 0, n do
    if not legal[v] then banned = v end
    local btn = W.button{x = x0 + v * (bw + gap), y = 172, w = bw, h = 18, label = tostring(v), tkey = one and TAKE[v] or nil,
      style = "primary", font = one and G.fonts.small or G.fonts.big, enabled = legal[v] == true,
      onClick = function() self.flow:predict(v) end}
    btn.value = v
    self.predictButtons[v + 1] = btn
  end
  -- a chi parla per ultimo si dice perché una scelta è spenta
  if one then
    self.predictPrompt = I18n.t(banned == 1 and "table.lastPass" or banned == 0 and "table.lastTake" or "table.takeOrNot")
  else
    self.predictPrompt = banned and I18n.t("table.lastNo", {n = banned}) or I18n.t("table.howMany")
  end
  self.hint = self.run:indovinoHint(m)
end

---------------------------------------------------------------- disegno

local function drawCardImg(img, x, y, r, sx, alpha, sy)
  local lg = love.graphics
  sx = sx or 1
  sy = sy or sx
  lg.setColor(0, 0, 0, 0.35 * (alpha or 1))
  local ox, oy = img:getWidth() / 2, img:getHeight() / 2
  lg.draw(img, snap(x + 1.5 * sy), snap(y + 2.5 * sy), r or 0, sx, sy, ox, oy)
  lg.setColor(1, 1, 1, alpha or 1)
  lg.draw(img, snap(x), snap(y), r or 0, sx, sy, ox, oy)
  lg.setColor(1, 1, 1, 1)
end

function Table:cardImage(card, faceUp)
  return faceUp and card and G.sprites.card[card.id] or G.sprites.back
end

function Table:drawLeftPanel()
  local F, S, run = G.fonts, G.sprites, self.run
  local lg = love.graphics
  local sh, L, bx = self.shown, self:panelLayout(), self.boxFx
  W.panel(4, 4, 96, 262, "dark")
  local half = L.w / 2 - 1.5
  W.stat(L.x, L.top, half, L.topH, I18n.t("table.giro"), tostring(math.max(1, run.giro)))
  W.stat(L.x + half + 3, L.top, half, L.topH, I18n.t("table.mano"), math.max(1, run.manoIndex) .. "/5")
  if L.boss then
    W.panel(L.x, L.boss, L.w, L.bossH, "boss")
    W.text(I18n.t("table.boss"), 52, L.boss + 4, {font = F.small, color = P.pink, align = "center"})
    W.text(Bosses.name(run.boss.id), 52, L.boss + 15, {font = F.small, color = P.white, align = "center"})
  end
  W.stat(L.x, L.score, L.w, L.scoreH, I18n.t("table.score"), Fmt.int(sh.score),
    {color = bx.score.v > 0.3 and P.white or P.gold, scale = 1.5, pulse = bx.score.v})
  -- fiches x molt: pulsano a ogni passo e "sbattono" al totale
  local y, h = L.box, L.boxH
  local slam = bx.slam.v
  local function box(x, w, fill, value, pulse)
    local k = 1 + pulse * 0.18 + slam * 0.3
    local cx, cy = x + w / 2, y + h / 2
    lg.push()
    lg.translate(cx, cy); lg.scale(k, k); lg.translate(-cx, -cy)
    lg.setColor(0, 0, 0, 0.4); W.roundRect(x + 0.75, y + 1.5, w, h, 4)
    lg.setColor(P.ink); W.roundRect(x, y, w, h, 4)
    lg.setColor(P.shade(fill, 0.56)); W.roundRect(x + 0.75, y + 0.75, w - 1.5, h - 1.5, 3.5)
    lg.setColor(fill); W.roundRect(x + 0.75, y + 0.75, w - 1.5, h - 3, 3.5)
    lg.setColor(P.mix(fill, P.white, 0.4)); lg.rectangle("fill", x + 4, y + 0.75, w - 8, 0.75)
    lg.setColor(1, 1, 1, 0.07); lg.rectangle("fill", x + 1.5, y + 1.5, w - 3, h * 0.42)
    if pulse > 0 then
      lg.setColor(1, 1, 1, math.min(1, pulse) * 0.35); W.roundRect(x + 0.75, y + 0.75, w - 1.5, h - 1.5, 3.5)
    end
    local text = Fmt.num(value)
    local ts = W.fitScale(F.big, text, w - 6, 1.5)
    lg.translate(cx, cy - 0.75); lg.scale(ts, ts)
    W.text(text, 0, -6.5, {font = F.big, color = P.white, align = "center"})
    lg.pop()
  end
  local bw = L.w / 2 - 6
  box(L.x, bw, P.chips, self.chips, bx.chips.v)
  W.text("×", 52, W.textY(F.big, y, h - 1), {font = F.big, color = P.white, align = "center"})
  box(L.x + L.w - bw, bw, P.mult, self.mult, bx.mult.v)
  W.lives(L.x, L.lives, L.w, I18n.t("table.lives"), sh.lives, L.heartSlots, sh.matto)
  -- monete e sorsi
  W.stat(L.x, L.coins, half, L.coinsH, I18n.t("shop.coins"), Fmt.int(sh.coins), {color = P.gold, icon = S.coin})
  W.stat(L.x + half + 3, L.coins, half, L.coinsH, I18n.t("table.sorsi"), Fmt.int(sh.sorsi))
  W.drawButtons(self.buttons)
end

function Table:drawJokers()
  local lg = love.graphics
  for i = 1, Config.maxJokers do
    local s = Layout.jokerSlot(i)
    local inst = self.run.jokers[i]
    if inst then
      local img = G.sprites.joker[inst.id]
      local b = self.jokerBounce[i]
      local k = 1 + (b and b.v or 0) * 0.25
      local bob = math.sin(self.t * 1.8 + i * 1.3) * 1
      drawCardImg(img, s.x, s.y + bob, math.sin(self.t * 1.2 + i) * 0.02 + (b and b.v or 0) * 0.08, k)
      if i == 1 and self.run:rules().disableLeftJoker then
        -- il Ladro lo ha disattivato: velo scuro e croce rossa
        lg.setColor(0, 0, 0, 0.55)
        W.roundRect(s.x - 15, s.y + bob - 21, 30, 42)
        lg.setColor(P.red)
        lg.setLineWidth(2)
        lg.line(s.x - 8, s.y + bob - 8, s.x + 8, s.y + bob + 8)
        lg.line(s.x + 8, s.y + bob - 8, s.x - 8, s.y + bob + 8)
        lg.setLineWidth(1)
        lg.setColor(1, 1, 1, 1)
      end
    else
      W.slot(s.x - 15, s.y - 21, 30, 42)
    end
  end
end

-- Jolly della colonna sotto il punto (x, y): indice e istanza.
function Table:jokerAt(x, y)
  for i, inst in ipairs(self.run.jokers) do
    local s = Layout.jokerSlot(i)
    if math.abs(x - s.x) <= 15 and math.abs(y - s.y) <= 21 then return i, inst end
  end
end

-- Gettone rotondo con un numero (o "?").
local function token(x, y, text, fill, pop)
  local lg = love.graphics
  local k = pop or 1
  if k <= 0 then return end
  lg.push()
  lg.translate(x, y); lg.scale(k, k)
  lg.setColor(0, 0, 0, 0.35); lg.circle("fill", 0.5, 1.5, 8.25)
  lg.setColor(P.ink); lg.circle("fill", 0, 0, 8.25)
  lg.setColor(P.shade(fill, 0.62)); lg.circle("fill", 0, 0, 7.5)
  lg.setColor(fill); lg.circle("fill", 0, -0.5, 7)
  -- tacche sul bordo e piattello al centro
  lg.setColor(P.ink[1], P.ink[2], P.ink[3], 0.55)
  for i = 0, 5 do
    local a = i * math.pi / 3 + math.pi / 6
    lg.arc("fill", 0, -0.5, 7, a - 0.2, a + 0.2)
  end
  lg.setColor(P.shade(fill, 0.62)); lg.circle("fill", 0, -0.25, 5.5)
  lg.setColor(P.mix(fill, P.white, 0.35)); lg.circle("fill", 0, -0.5, 5.25)
  lg.pop()
  if k > 0.6 then
    W.text(text, x, W.textY(G.fonts.big, y - 7.5, 14), {font = G.fonts.big, color = P.ink, align = "center", shadow = false})
  end
end

-- Contatore delle prese (rimbalza quando cresce).
function Table:trickCounter(p, x, y, value, ok)
  local lg = love.graphics
  local b = self.bounce[p]
  local k = 1 + (b and b.v or 0) * 0.6
  lg.push()
  lg.translate(x, y); lg.scale(k, k)
  lg.setColor(P.ink); W.roundRect(-7, -5.5, 14, 11)
  lg.setColor(ok and P.greenDark or P.panelLight); lg.rectangle("fill", -6, -4.5, 12, 9)
  lg.setColor(1, 1, 1, 1)
  W.text(tostring(value), 0, W.textY(G.fonts.small, -4.5, 9), {font = G.fonts.small, color = P.white, align = "center"})
  lg.pop()
end

-- Ritratto e nome di chi siede al posto p.
function Table:botImage(p) return G.sprites.bot[self.bots[p].who] end
function Table:playerName(p) return p == 1 and I18n.t("table.you") or self.bots[p].name end

-- Cuore piccolo con il numero di vite.
local function livesTag(x, y, n, matto)
  local lg, S = love.graphics, G.sprites
  lg.setColor(P.ink); W.roundRect(x - 10, y - 5.5, 20, 11)
  lg.setColor(P.panelLight); lg.rectangle("fill", x - 9, y - 4.5, 18, 9)
  lg.setColor(1, 1, 1, 1)
  lg.draw(n <= 0 and S.heartEmpty or matto and S.heartFool or S.heart, x - 8, y - S.heart:getHeight() * 0.45, 0, 0.9, 0.9)
  W.text(tostring(n), x + 5, W.textY(G.fonts.small, y - 4.5, 9), {font = G.fonts.small, color = P.white, align = "center"})
end

function Table:drawSeatName(p, x, y)
  local b = self.bots[p]
  W.text(b.name, x, y, {font = G.fonts.small, color = b.lives > 0 and P.cream or P.textDim, align = "center"})
  livesTag(x - 22, y - 9, b.lives, b.matto)
end

-- Occhio sopra la carta svelata dal Baro.
local function eye(x, y)
  local lg = love.graphics
  lg.setColor(P.ink); lg.ellipse("fill", x, y, 6, 3.5)
  lg.setColor(P.white); lg.ellipse("fill", x, y, 5, 2.5)
  lg.setColor(P.purple); lg.circle("fill", x, y, 2)
  lg.setColor(P.ink); lg.circle("fill", x, y, 1)
  lg.setColor(1, 1, 1, 1)
end

function Table:drawBots()
  local lg = love.graphics
  local S, run, m = G.sprites, self.run, self.mano
  local seats = Layout.seats(self:botCount())
  local hidePred = run:rules().hidePredictions and m and m.phase ~= "done"
  local baro = self:canBaro()
  for p = 2, self:botCount() + 1 do
    local s = seats[p]
    local x, y = s.x, s.y
    local active = m and m.turn == p and (m.phase == "predict" or m.phase == "play")
    -- piastra e ritratto
    if baro then
      local hov = math.abs(self.mouse.x - x) <= 14 and math.abs(self.mouse.y - y) <= 14
      local a = (hov and 0.9 or 0.45) + 0.3 * math.sin(self.t * 5 + p)
      lg.setColor(P.purple[1], P.purple[2], P.purple[3], a)
      W.roundRect(x - 17, y - 17, 34, 34, 4.5)
    elseif active then
      local a = 0.55 + 0.45 * math.sin(self.t * 6)
      lg.setColor(P.gold[1], P.gold[2], P.gold[3], a)
      W.roundRect(x - 16, y - 16, 32, 32, 4)
    end
    W.portrait(self:botImage(p), x, y)
    if self:seatOut(p) then
      lg.setColor(P.ink[1], P.ink[2], P.ink[3], 0.65); lg.rectangle("fill", x - 12, y - 12, 24, 24)
      lg.setColor(1, 1, 1, 1)
    end
    self:drawSeatName(p, x, y + 15)
    if m and m.dealer == p then token(x - 20, y - 9, I18n.t("table.dealer"), P.white, 1) end
    local tok = self.tokens[p]
    if tok then token(x + 20, y - 9, hidePred and "?" or tostring(tok.value), P.gold, tok.pop) end
    if m and m.phase ~= "predict" and m.phase ~= "deal" then
      local tw = self:shownTricks(p)
      self:trickCounter(p, x + 20, y + 6, tw, tok and not hidePred and tw == tok.value)
    end
    -- carte in mano: dorsi piccoli, o la carta scoperta nella mano da una carta
    local n = self.botCards[p] or 0
    for i = 1, n do
      local landed = true
      for _, fl in ipairs(self.flying) do
        if fl.player == p and fl.slot == i then landed = false end
      end
      if landed then
        if m and m.handSize == 1 and m.hands[p][1] then
          local fx, fy = self:frontPos(p)
          drawCardImg(self:cardImage(m.hands[p][1], true), fx, fy, math.sin(self.t * 1.5 + p) * 0.03, FRONT_SCALE)
        else
          local bx, by = self:backPos(p, i)
          drawCardImg(S.back, bx, by, (i - (n + 1) / 2) * 0.08, BACK_SCALE)
        end
      end
    end
    -- carta svelata dal Baro
    local rc = self.revealed[p]
    if rc then
      local rx, ry = self:revealPos(p)
      drawCardImg(S.card[rc.id], rx, ry, 0, 0.55)
      eye(rx, ry - 19 + math.sin(self.t * 3) * 1)
    end
  end
end

function Table:drawDeck()
  local m = self.mano
  if not m then return end
  local remaining = self:totalCards() - self.dealt
  if remaining <= 0 then return end
  local d = Layout.DECK
  local layers = math.min(6, math.ceil(remaining / 4))
  for i = 1, layers do drawCardImg(G.sprites.back, d.x, d.y - i * 1, 0) end
end

function Table:drawTrick()
  local lg = love.graphics
  for _, tc in ipairs(self.trick) do
    local k = Ease.backOut(clamp01(tc.t / tc.dur))
    local x = tc.x0 + (tc.tx - tc.x0) * k
    local y = tc.y0 + (tc.ty - tc.y0) * k
    local r = tc.r0 + (tc.tr - tc.r0) * k
    local s = tc.s0 + (1 - tc.s0) * clamp01(tc.t / tc.dur)
    local alpha = 1
    local sx = s
    local faceUp = true
    if tc.faceDown then
      -- si scopre girando: scala x 1 -> 0 -> 1
      local f = clamp01(tc.t / tc.dur)
      sx = s * math.abs(math.cos(math.pi * f))
      faceUp = f >= 0.5
    end
    if tc.flash and tc.flash < 0.4 then
      x = x + math.sin(tc.flash * 70) * 1.5 * (1 - tc.flash / 0.4)
    end
    if tc.slide and tc.slide.t > 0 then
      local q = Ease.quadOut(clamp01(tc.slide.t / tc.slide.dur))
      x = x + (tc.slide.x - x) * q
      y = y + (tc.slide.y - y) * q
      s = s * (1 - 0.6 * q); sx = s
      alpha = 1 - q
    end
    local img = self:cardImage(tc.card, faceUp)
    if tc.flash then
      -- alone dorato dietro la carta vincente
      local a = (tc.flash < 0.4 and (0.6 + 0.4 * math.sin(tc.flash * 30)) or 0.8) * alpha
      lg.push()
      lg.translate(snap(x), snap(y)); lg.rotate(r); lg.scale(sx, s)
      lg.setColor(P.gold[1], P.gold[2], P.gold[3], a * 0.45)
      W.roundRect(-HALF_W - 4, -HALF_H - 4, HALF_W * 2 + 8, HALF_H * 2 + 8)
      lg.setColor(P.gold[1], P.gold[2], P.gold[3], a)
      W.roundRect(-HALF_W - 2, -HALF_H - 2, HALF_W * 2 + 4, HALF_H * 2 + 4)
      lg.pop()
      lg.setColor(1, 1, 1, 1)
    end
    drawCardImg(img, x, y, r, sx, alpha, s)
    if tc.flash and tc.flash < 0.4 then
      local a = 0.6 * (0.5 + 0.5 * math.cos(tc.flash * 40))
      lg.setBlendMode("add")
      lg.setColor(1, 1, 1, a)
      lg.draw(img, snap(x), snap(y), r, sx, s, HALF_W, HALF_H)
      lg.setBlendMode("alpha")
      lg.setColor(1, 1, 1, 1)
    end
    tc.drawX, tc.drawY = x, y
  end
  for _, tc in ipairs(self.trick) do self:drawAceMark(tc) end
end

function Table:drawHand()
  local m = self.mano
  if not m then return end
  local hidden = self:humanHidden()
  for idx, v in ipairs(self.hand) do
    if v.arrived and v.x then
      local wob = math.sin(self.t * 2 + idx * 1.7) * 1
      local rot = v.r + v.tilt + math.sin(self.t * 1.5 + idx) * 0.015
      local up, sx = not hidden, 1
      if v.flip then up = v.flip >= 0.5; sx = math.abs(math.cos(math.pi * v.flip)) end
      drawCardImg(self:cardImage(v.card, up), v.x, v.y + wob - v.lift, rot, sx, 1, 1)
      if v == self.selected then
        love.graphics.setColor(P.gold[1], P.gold[2], P.gold[3], 0.6 + 0.4 * math.sin(self.t * 8))
        love.graphics.rectangle("fill", v.x - 8, v.y - v.lift + HALF_H + 3, 16, 2)
        love.graphics.setColor(1, 1, 1, 1)
      end
      if hidden and not v.flip and m.handSize == 1 and not (self.predictButtons and self.hint) then
        W.text("?", v.x, v.y - HALF_H - 16 + math.sin(self.t * 3) * 2,
          {font = G.fonts.big, color = P.gold, align = "center"})
      end
    end
  end
end

function Table:drawFlying()
  local hidden = self:humanHidden()
  for _, fl in ipairs(self.flying) do
    local k = Ease.quadOut(math.min(1, fl.t / fl.dur))
    local tx, ty, tr, ts = self:flightTarget(fl)
    local x = fl.x0 + (tx - fl.x0) * k
    local y = fl.y0 + (ty - fl.y0) * k - math.sin(math.pi * k) * 14
    local r = (1 - k) * 0.9 + tr * k
    local s = 1 + (ts - 1) * k
    local faceUp
    if fl.player == 1 then faceUp = not hidden else faceUp = self.mano.handSize == 1 end
    drawCardImg(self:cardImage(fl.card, faceUp), x, y, r, s)
  end
end

function Table:drawInfo()
  local F, m = G.fonts, self.mano
  if not m then return end
  local box = Layout.INFO
  W.panel(box.x, box.y, box.w, 38, "dark")
  local tok = self.tokens[1]
  W.text(I18n.t("table.pred"), box.x + 6, box.y + 6, {font = F.small, color = P.textDim})
  W.text(tok and tostring(tok.value) or "-", box.x + box.w - 6, box.y + 4, {font = F.big, color = P.gold, align = "right"})
  W.text(I18n.t("table.tricks"), box.x + 6, box.y + 21, {font = F.small, color = P.textDim})
  local tw = self:shownTricks(1)
  local b = self.bounce[1]
  local k = 1 + (b and b.v or 0) * 0.6
  local cx, cy = box.x + box.w - 10, box.y + 26
  love.graphics.push()
  love.graphics.translate(cx, cy); love.graphics.scale(k, k)
  W.text(tostring(tw), 4, -7, {font = F.big, color = (tok and tw == tok.value) and P.green or P.white, align = "right"})
  love.graphics.pop()
  if m.dealer == 1 then token(box.x - 2, box.y - 2, I18n.t("table.dealer"), P.white, 1) end
  if self.flow:waitingHuman() == "play" and not self.choice then
    W.text(I18n.t("table.yourTurn"), 268, 158, {font = F.small, color = P.gold, align = "center",
      alpha = 0.6 + 0.4 * math.sin(self.t * 5)})
  end
  W.drawButtons(self.ripButtons)
  W.drawButton(self.playButton)
end

-- Barra del tempo con La Fretta: rossa sotto i 3 secondi.
function Table:drawTimer()
  local left = self.flow:timeLeft()
  if not left then return end
  local limit = self.run:rules().timer or 8
  local lg = love.graphics
  local x, y, w = 196, 148, 144
  local f = clamp01(left / limit)
  lg.setColor(P.ink); W.roundRect(x - 1, y - 1, w + 2, 6, 3)
  lg.setColor(P.panel); W.roundRect(x, y, w, 4, 2)
  local col = left < 3 and P.red or P.gold
  if left < 3 then
    local a = 0.7 + 0.3 * math.sin(self.t * 14)
    lg.setColor(col[1], col[2], col[3], a)
  else
    lg.setColor(col)
  end
  W.roundRect(x, y, w * f, 4, 2)
  lg.setColor(1, 1, 1, 1)
  W.text(string.format("%d", math.ceil(left)), x + w + 6, y - 3, {font = G.fonts.small, color = col})
end

function Table:drawPredict()
  if not self.predictButtons then return end
  local F = G.fonts
  local a = 0.87 + 0.13 * math.sin(self.t * 4)
  local lg, prompt = love.graphics, self.predictPrompt
  local k = math.min(1, 204 / F.small:getWidth(prompt))      -- tra i due posti ai lati
  lg.push()
  lg.translate(268, 158 + (1 - k) * 4); lg.scale(k, k)
  W.text(prompt, 0, 0, {font = F.small, color = P.cream, align = "center", alpha = a})
  lg.pop()
  W.drawButtons(self.predictButtons)
  if self.hint then
    local txt = I18n.t("table.hint", {n = self.mano.handSize == 1 and I18n.t(TAKE[self.hint]) or self.hint})
    local w = F.small:getWidth(txt) + 10
    love.graphics.setColor(P.ink[1], P.ink[2], P.ink[3], 0.8)
    W.roundRect(math.floor(268 - w / 2), 193, w, 11)
    W.text(txt, 268, 195, {font = F.small, color = P.pinkLight, align = "center"})
  end
end

-- Tooltip: carta della mano o della presa sotto il cursore.
function Table:drawTooltip()
  if self:bossTooltip() then return end
  local card, high
  if self.hovered and (not self:humanHidden() or self.hovered.flip) then card = self.hovered.card end
  if not card then
    for i = #self.trick, 1, -1 do
      local tc = self.trick[i]
      if tc.drawX and not tc.slide and math.abs(self.mouse.x - tc.drawX) <= HALF_W
         and math.abs(self.mouse.y - tc.drawY) <= HALF_H then
        card, high = tc.card, tc.high
        break
      end
    end
  end
  if card then
    W.tooltip(Cards.name(card) .. " — " .. Cards.strengthLabel(card, self.run:rules(), high), self.mouse.x, self.mouse.y)
    return
  end
  if self:legendTooltip() then return end
  local ji, inst = self:jokerAt(self.mouse.x, self.mouse.y)
  if inst then
    W.tooltip(JokerInfo.text(inst, ji, self.run), self.mouse.x, self.mouse.y, {width = 130})
  end
end

function Table:draw()
  self:drawLeftPanel()
  self:drawJokers()
  self:drawLegend()
  self:drawBots()
  self:drawDeck()
  self:drawTrick()
  self:drawTimer()
  self:drawInfo()
  self:drawHand()
  self:drawPredict()
  self:drawAce()
  self:drawFlying()
  self:drawEndMano(drawCardImg)
  self:drawBanner()
  self:drawIntro()
  self:drawTooltip()
end

---------------------------------------------------------------- input

function Table:pointer(x, y)
  self.mouse.x, self.mouse.y = x, y
end

function Table:press(x, y)
  if self:skipIntro() then return end
  if self:skipEndMano() then return end
  if self.predictButtons and W.pressButtons(self.predictButtons, x, y) then return end
  if self.choice and W.pressButtons(self.choice.buttons, x, y) then return end
  if W.pressButtons(self.buttons, x, y) then return end
  if W.pressButtons({self.playButton}, x, y) then return end
  if W.pressButtons(self.ripButtons, x, y) then return end
  if self:canBaro() then
    local seats = Layout.seats(self:botCount())
    for p = 2, self:botCount() + 1 do
      local s = seats[p]
      if math.abs(x - s.x) <= 14 and math.abs(y - s.y) <= 14 then self:useBaro(p); return end
    end
  end
  if self.hovered then self:clickHand(self.hovered) end
end

function Table:openPause()
  -- abbandonare conta come fine partita: il record si aggiorna
  Scenes.push("pause", {onAbandon = function() Scenes.go("gameOver", {run = self.run, abandoned = true}) end})
end

function Table:key(k)
  if k == "escape" then if not self:cancelAce() then self:openPause() end return end
  if self.choice and (k == "left" or k == "right") then W.click(self.choice.buttons[k == "left" and 1 or 2]); return end
  if k == "return" or k == "space" then self:playSelected(); return end
  if tonumber(k) and self.predictButtons then
    for _, b in ipairs(self.predictButtons) do
      if b.value == tonumber(k) and b.enabled then W.click(b) end
    end
  end
end

Table.drawCardImg, Table.token, Table.livesTag = drawCardImg, token, livesTag

require("src.ui.table.ace")(Table)
require("src.ui.table.end_mano")(Table)
require("src.ui.table.intro")(Table)
require("src.ui.table.legend")(Table)

return Table

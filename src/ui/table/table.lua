-- Scena del tavolo: disegna la partita e trasforma gli eventi del Flow in
-- animazioni. Ogni evento chiama done() quando la scena è pronta al successivo.
local P = require("src.gfx.palette")
local W = require("src.ui.widgets")
local Scenes = require("src.ui.scenes")
local Layout = require("src.ui.table.layout")
local Flow = require("src.flow.flow")
local Fmt = require("src.core.fmt")
local Config = require("src.core.config")
local Sfx = require("src.audio.sfx")
local Ease = require("src.gfx.tween").ease

local Table = {}

local HALF_W, HALF_H = 17, 26
local BACK_SCALE = 0.3

local function snap(v) return math.floor(v * 2 + 0.5) / 2 end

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
  self.speedOverride = params.speed
  self.t = 0
  self.timers = {}
  self.mouse = {x = -100, y = -100}
  self.chips, self.mult = 0, 0
  self.buttons = {
    W.button{x = 12, y = 246, w = 80, h = 14, label = "Pausa", style = "ghost", onClick = function() self:openPause() end},
  }
  self:resetMano(nil)
  self:newFlow()
end

function Table:newFlow()
  local scene = self
  self.flow = Flow.new(self.run, {
    onEvent = function(ev, done) scene:onEvent(ev, done) end,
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
  self.flying = {}
  self.botCards = {}
  self.hand = {}        -- carte del giocatore arrivate o in volo
  self.tokens = {}      -- gettoni delle previsioni
  self.dealt = 0
  self.predictButtons = nil
  self.hovered = nil
end

---------------------------------------------------------------- eventi

function Table:onEvent(ev, done)
  local mano = self.flow.mano
  if mano ~= self.mano then self:resetMano(mano) end
  local h = self["on_" .. ev.type]
  if h then h(self, ev, done) else done() end
end

function Table:on_giroStart(ev, done)
  G.display.setTheme(ev.boss and "boss" or "normal")
  done()
end

-- Le carte coperte per il giocatore: mano da una carta (sulla fronte) e,
-- con Il Buio, finché non ha fatto la previsione.
function Table:humanHidden()
  local m = self.mano
  if not m then return false end
  if m.handSize == 1 then return true end
  return self.run:rules().blindPredict and m.predictions[1] == nil
end

function Table:backPos(p, i)
  local s = Layout.seats(self.run.nBots)[p]
  local n = self.mano and self.mano.handSize or 5
  local x0 = s.x - ((n - 1) * 5) / 2
  return x0 + (i - 1) * 5, s.y + 33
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
    self.botCards[ev.player] = self.botCards[ev.player] or 0
    fl.slot = self.botCards[ev.player] + 1
    self.botCards[ev.player] = fl.slot    -- posto prenotato; la carta compare all'arrivo
    fl.reserved = true
  end
  self.flying[#self.flying + 1] = fl
  Sfx.play("deal", 0.9 + love.math.random() * 0.2)
  self:after(0.12 / spd, done)
end

function Table:on_predict(ev, done)
  local spd = self:speed()
  local tok = {value = ev.value, pop = 0}
  self.tokens[ev.player] = tok
  if G.tween then G.tween:to(tok, 0.32 / spd, {pop = 1}, "backOut") else tok.pop = 1 end
  Sfx.play("click")
  if ev.player == 1 then self.predictButtons = nil end
  self:after(0.25 / spd, done)
end

---------------------------------------------------------------- aggiornamento

function Table:flightTarget(fl)
  if fl.player == 1 then
    local slots = Layout.hand(self.mano.handSize)
    local s = slots[fl.vis.slot]
    return s.x, s.y, s.r, 1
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
      if fl.vis then fl.vis.arrived = true end
      table.remove(self.flying, i)
    else
      i = i + 1
    end
  end
  self:updateHand(dt)
  self.flow:update(dt)
  if self.flow:waitingHuman() == "predict" and not self.predictButtons then self:buildPredictButtons() end
  if self.predictButtons then W.updateButtons(self.predictButtons, self.mouse.x, self.mouse.y) end
  W.updateButtons(self.buttons, self.mouse.x, self.mouse.y)
  if self.flow.finished == "giroEnd" then
    self:newFlow()      -- il negozio arriva con il task del fine giro
  elseif self.flow.finished == "gameOver" then
    Scenes.go("title")
  end
end

-- Ondeggio, sollevamento e inclinazione verso il cursore.
function Table:updateHand(dt)
  if not self.mano then return end
  local slots = Layout.hand(self.mano.handSize)
  local hov
  for idx = #self.hand, 1, -1 do
    local v = self.hand[idx]
    local s = slots[v.slot]
    if v.arrived and s and not hov and math.abs(self.mouse.x - s.x) <= HALF_W
       and math.abs(self.mouse.y - (s.y - v.lift)) <= HALF_H then
      hov = v
    end
  end
  if hov ~= self.hovered then
    if hov then Sfx.play("hover") end
    self.hovered = hov
  end
  local k = math.min(1, dt * 14)
  for _, v in ipairs(self.hand) do
    local s = slots[v.slot]
    local tl, tt = 0, 0
    if v == hov and s then
      tl = 6
      tt = math.max(-1, math.min(1, (self.mouse.x - s.x) / HALF_W)) * 0.12
    end
    v.lift = v.lift + (tl - v.lift) * k
    v.tilt = v.tilt + (tt - v.tilt) * k
  end
end

---------------------------------------------------------------- previsione

function Table:buildPredictButtons()
  local m = self.mano
  local legal = {}
  for _, v in ipairs(m:legalPredictions(1)) do legal[v] = true end
  local n = m.handSize
  local bw, gap = 20, 4
  local total = (n + 1) * bw + n * gap
  local x0 = math.floor(268 - total / 2)
  self.predictButtons = {}
  for v = 0, n do
    local b = W.button{x = x0 + v * (bw + gap), y = 172, w = bw, h = 18, label = tostring(v),
      style = "primary", font = G.fonts.big, enabled = legal[v] == true,
      onClick = function() self.flow:predict(v) end}
    self.predictButtons[#self.predictButtons + 1] = b
  end
  self.hint = self.run:indovinoHint(m)
end

---------------------------------------------------------------- disegno

local function drawCardImg(img, x, y, r, s, alpha)
  local lg = love.graphics
  s = s or 1
  lg.setColor(0, 0, 0, 0.35 * (alpha or 1))
  lg.draw(img, snap(x + 1.5 * s), snap(y + 2.5 * s), r or 0, s, s, HALF_W, HALF_H)
  lg.setColor(1, 1, 1, alpha or 1)
  lg.draw(img, snap(x), snap(y), r or 0, s, s, HALF_W, HALF_H)
  lg.setColor(1, 1, 1, 1)
end

function Table:cardImage(card, faceUp)
  if faceUp and card then return G.sprites.card[card.id] end
  return G.sprites.back
end

function Table:drawLeftPanel()
  local F, S, run = G.fonts, G.sprites, self.run
  local lg = love.graphics
  W.panel(4, 4, 96, 262, "dark")
  W.text("GIRO", 12, 12, {font = F.small, color = P.textDim})
  W.text(tostring(math.max(1, run.giro)), 12, 21, {font = F.big, color = P.white})
  W.text("MANO", 54, 12, {font = F.small, color = P.textDim})
  W.text(math.max(1, run.manoIndex) .. "/5", 54, 21, {font = F.big, color = P.white})
  local y = 36
  if run.boss then
    W.panel(8, y, 88, 30, "boss")
    W.text(run.boss.name, 52, y + 5, {font = F.small, color = P.white, align = "center"})
    W.text("BOSS", 52, y + 16, {font = F.small, color = P.pink, align = "center"})
    y = y + 34
  end
  -- vite
  W.text("VITE", 12, y, {font = F.small, color = P.textDim})
  local shown = math.max(5, run.lives)
  for i = 1, shown do
    local col, row = (i - 1) % 5, math.floor((i - 1) / 5)
    local img = i <= run.lives and S.heart or S.heartEmpty
    lg.draw(img, 12 + col * 11, y + 10 + row * 10)
  end
  y = y + 10 + math.ceil(shown / 5) * 10 + 6
  -- punteggio
  W.text("PUNTI", 12, y, {font = F.small, color = P.textDim})
  W.text(Fmt.int(run.score), 92, y + 10, {font = F.big, color = P.gold, align = "right"})
  y = y + 26
  -- fiches x molt
  W.panel(8, y, 40, 20, "light")
  lg.setColor(P.chips); W.roundRect(10, y + 2, 36, 16)
  W.text(Fmt.int(self.chips), 28, W.textY(F.big, y + 2, 16), {font = F.big, color = P.white, align = "center"})
  W.text("×", 52, W.textY(F.big, y + 2, 16), {font = F.big, color = P.white, align = "center"})
  W.panel(56, y, 40, 20, "light")
  lg.setColor(P.mult); W.roundRect(58, y + 2, 36, 16)
  W.text(Fmt.int(self.mult), 76, W.textY(F.big, y + 2, 16), {font = F.big, color = P.white, align = "center"})
  y = y + 28
  -- monete e sorsi
  lg.setColor(1, 1, 1, 1)
  lg.draw(S.coin, 12, y)
  W.text(Fmt.int(run.coins), 24, y - 1, {font = F.big, color = P.gold})
  W.text("Sorsi: " .. Fmt.int(run.sorsi), 12, y + 14, {font = F.small, color = P.textDim})
  W.drawButtons(self.buttons)
end

function Table:drawJokers()
  local lg = love.graphics
  for i = 1, Config.maxJokers do
    local s = Layout.jokerSlot(i)
    local inst = self.run.jokers[i]
    if inst then
      local img = G.sprites.joker[inst.id]
      local bob = math.sin(self.t * 1.8 + i * 1.3) * 1
      drawCardImg(img, s.x, s.y + bob, math.sin(self.t * 1.2 + i) * 0.02)
    else
      lg.setColor(1, 1, 1, 0.08)
      W.roundRect(s.x - 15, s.y - 21, 30, 42)
      lg.setColor(1, 1, 1, 1)
    end
  end
end

-- Gettone rotondo con un numero (o "?").
local function token(x, y, text, fill, pop)
  local lg = love.graphics
  local k = pop or 1
  if k <= 0 then return end
  lg.push()
  lg.translate(x, y); lg.scale(k, k)
  lg.setColor(P.ink); lg.circle("fill", 0, 0.5, 7.5)
  lg.setColor(fill); lg.circle("fill", 0, 0, 6.5)
  lg.setColor(1, 1, 1, 0.35); lg.rectangle("fill", -3, -5, 6, 1)
  lg.pop()
  if k > 0.6 then
    W.text(text, x, W.textY(G.fonts.big, y - 7, 14), {font = G.fonts.big, color = P.ink, align = "center", shadow = false})
  end
end

function Table:drawBots()
  local lg = love.graphics
  local F, S, run, m = G.fonts, G.sprites, self.run, self.mano
  local seats = Layout.seats(run.nBots)
  local hidePred = run:rules().hidePredictions and m and m.phase ~= "done"
  for p = 2, run.nBots + 1 do
    local s = seats[p]
    local x, y = s.x, s.y
    local active = m and m.turn == p and (m.phase == "predict" or m.phase == "play")
    -- piastra e ritratto
    if active then
      local a = 0.55 + 0.45 * math.sin(self.t * 6)
      lg.setColor(P.gold[1], P.gold[2], P.gold[3], a)
      W.roundRect(x - 16, y - 16, 32, 32)
    end
    lg.setColor(P.ink); W.roundRect(x - 14, y - 14, 28, 28)
    lg.setColor(P.panel); lg.rectangle("fill", x - 13, y - 13, 26, 26)
    lg.setColor(1, 1, 1, 1)
    lg.draw(S.bot[p - 1], x - 12, y - 12)
    W.text(run:botName(p), x, y + 15, {font = F.small, color = P.cream, align = "center"})
    -- mazziere
    if m and m.dealer == p then token(x - 20, y - 9, "M", P.white, 1) end
    -- previsione e prese
    local tok = self.tokens[p]
    if tok then
      token(x + 20, y - 9, hidePred and "?" or tostring(tok.value), P.gold, tok.pop)
    end
    if m and m.phase ~= "predict" and m.phase ~= "deal" then
      local tw = m.tricksWon[p] or 0
      local ok = tok and not hidePred and tw == tok.value
      lg.setColor(P.ink); W.roundRect(x + 13, y + 1, 14, 11)
      lg.setColor(ok and P.greenDark or P.panelLight); lg.rectangle("fill", x + 14, y + 2, 12, 9)
      W.text(tostring(tw), x + 20, W.textY(F.small, y + 2, 9), {font = F.small, color = P.white, align = "center"})
    end
    -- carte in mano: dorsi piccoli, o scoperte nella mano da una carta
    local n = self.botCards[p] or 0
    for i = 1, n do
      local landed = true
      for _, fl in ipairs(self.flying) do
        if fl.player == p and fl.slot == i then landed = false end
      end
      if landed then
        local bx, by = self:backPos(p, i)
        if m and m.handSize == 1 and m.hands[p][1] then
          drawCardImg(S.card[m.hands[p][1].id], x, by + 4, 0, 0.5)
        else
          drawCardImg(S.back, bx, by, (i - (n + 1) / 2) * 0.08, BACK_SCALE)
        end
      end
    end
  end
end

function Table:drawDeck()
  local m = self.mano
  if not m then return end
  local remaining = m.handSize * m.nPlayers - self.dealt
  if remaining <= 0 then return end
  local d = Layout.DECK
  local layers = math.min(6, math.ceil(remaining / 4))
  for i = 1, layers do drawCardImg(G.sprites.back, d.x, d.y - i * 1, 0) end
end

function Table:drawHand()
  local m = self.mano
  if not m then return end
  local slots = Layout.hand(m.handSize)
  local hidden = self:humanHidden()
  for idx, v in ipairs(self.hand) do
    local s = slots[v.slot]
    if v.arrived and s then
      local wob = math.sin(self.t * 2 + idx * 1.7) * 1
      local rot = s.r + v.tilt + math.sin(self.t * 1.5 + idx) * 0.015
      drawCardImg(self:cardImage(v.card, not hidden), s.x, s.y + wob - v.lift, rot)
      if hidden and m.handSize == 1 then
        W.text("?", s.x, s.y - HALF_H - 14 + math.sin(self.t * 3) * 1.5,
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
  W.text("PREV", box.x + 6, box.y + 6, {font = F.small, color = P.textDim})
  W.text(tok and tostring(tok.value) or "-", box.x + box.w - 6, box.y + 4, {font = F.big, color = P.gold, align = "right"})
  W.text("PRESE", box.x + 6, box.y + 21, {font = F.small, color = P.textDim})
  W.text(tostring(m.tricksWon[1] or 0), box.x + box.w - 6, box.y + 19, {font = F.big, color = P.white, align = "right"})
  if m.dealer == 1 then token(box.x - 2, box.y - 2, "M", P.white, 1) end
end

function Table:drawPredict()
  if not self.predictButtons then return end
  local F = G.fonts
  local a = 0.75 + 0.25 * math.sin(self.t * 4)
  W.text("Quante prese farai?", 268, 158, {font = F.small, color = P.cream, align = "center", alpha = a})
  local left = self.flow:timeLeft()
  if left then
    W.text(string.format("%d", math.ceil(left)), 340, 175, {font = F.big, color = P.red})
  end
  W.drawButtons(self.predictButtons)
  if self.hint then
    local txt = "L'Indovino dice: " .. self.hint
    local w = F.small:getWidth(txt) + 10
    love.graphics.setColor(P.ink[1], P.ink[2], P.ink[3], 0.8)
    W.roundRect(math.floor(268 - w / 2), 193, w, 11)
    W.text(txt, 268, 195, {font = F.small, color = P.pinkLight, align = "center"})
  end
end

function Table:draw()
  self:drawLeftPanel()
  self:drawJokers()
  self:drawBots()
  self:drawDeck()
  self:drawInfo()
  self:drawHand()
  self:drawPredict()
  self:drawFlying()
end

---------------------------------------------------------------- input

function Table:pointer(x, y)
  self.mouse.x, self.mouse.y = x, y
end

function Table:press(x, y)
  if self.predictButtons then W.pressButtons(self.predictButtons, x, y) end
  W.pressButtons(self.buttons, x, y)
end

function Table:openPause()
  Scenes.push("pause", {onAbandon = function() Scenes.go("title") end})
end

function Table:key(k)
  if k == "escape" then self:openPause(); return end
  local n = tonumber(k)
  if n and self.flow:waitingHuman() == "predict" then
    for _, b in ipairs(self.predictButtons or {}) do
      if b.label == k and b.enabled then W.click(b) end
    end
  end
end

return Table

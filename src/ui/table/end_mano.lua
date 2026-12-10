-- Fine mano al tavolo: riepilogo delle previsioni, sequenza del punteggio,
-- vite perse (sorsi) e premi dei jolly. Aggiunge metodi alla scena Table.
local P = require("src.gfx.palette")
local W = require("src.ui.widgets")
local Layout = require("src.ui.table.layout")
local Fmt = require("src.core.fmt")
local I18n = require("src.i18n")
local Config = require("src.core.config")
local Sfx = require("src.audio.sfx")
local Ease = require("src.gfx.tween").ease
local ScoringAnim = require("src.ui.table.scoring_anim")

-- Versioni chiare di fiches e verde: le scritte restano leggibili sul tappeto.
local CHIPS_LIGHT = {0.61, 0.82, 1, 1}
local GREEN_LIGHT = {0.56, 0.85, 0.54, 1}

local function clamp01(v) return math.max(0, math.min(1, v)) end
local snap = require("src.gfx.display").snap

local num = Fmt.num

local function effectText(eff)
  local parts, col = {}, CHIPS_LIGHT
  if eff.fiches then parts[#parts + 1] = "+" .. num(eff.fiches) end
  if eff.molt then parts[#parts + 1] = I18n.t("effect.molt", {n = num(eff.molt)}); col = P.mult end
  if eff.xmolt then parts[#parts + 1] = "×" .. num(eff.xmolt); col = P.mult end
  return table.concat(parts, " "), col
end

local function tween(obj, dur, target, ease, onDone)
  if G.tween then return G.tween:to(obj, dur, target, ease, onDone) end
  for k, v in pairs(target) do obj[k] = v end
  if onDone then onDone() end
end

local function fx() return G.fx end

return function(Table)

---------------------------------------------------------------- stato

-- Valori mostrati nel pannello: restano indietro rispetto alla partita
-- finché l'animazione non li "consegna" (il punteggio vola, i cuori si spezzano).
function Table:syncShown()
  local r = self.run
  self.shown = {score = r.score, lives = r.lives, coins = r.coins, sorsi = r.sorsi, matto = r.mattoMine}
end

function Table:resetEndMano()
  self:syncShown()
  self.jokerBounce = {}
  self.boxFx = {chips = {v = 0}, mult = {v = 0}, slam = {v = 0}, score = {v = 0}}
  self.breaking = {}
  self.anim = nil
  self.scoreCards = nil
  self.summary = nil
  self.totalFly = nil
  self.banner = nil
end

-- Posizioni delle righe del pannello di sinistra: il blocco in alto (giro,
-- boss, punti, fiches x molt, vite) si stringe quando le righe sono tante;
-- monete e sorsi restano in fondo, sopra Pausa.
function Table:panelLayout()
  local L = {x = 10, w = 84, top = 11, topH = 27, bossH = 30, scoreH = 38, boxH = 26, coins = 214, coinsH = 27}
  L.heartSlots = math.max(5, self.shown.lives, self.run.lives)
  L.livesH = W.livesHeight(L.heartSlots)
  local boss = self.run.boss ~= nil
  local used = L.topH + (boss and L.bossH or 0) + L.scoreH + L.boxH + L.livesH
  local gap = math.min(7, (L.coins - 2 - L.top - used) / (boss and 5 or 4))
  local y = L.top + L.topH + gap
  if boss then L.boss = y; y = y + L.bossH + gap end
  L.score = y; y = y + L.scoreH + gap
  L.box = y; y = y + L.boxH + gap
  L.lives = y
  return L
end

function Table:heartPos(i)
  local L = self:panelLayout()
  return W.heartPos(L.x, L.lives, L.w, i)
end

function Table:bounceJoker(i)
  local b = {v = 1}
  self.jokerBounce[i] = b
  tween(b, 0.55, {v = 0}, "elasticOut")
end

function Table:pulseBox(which)
  local b = self.boxFx[which]
  b.v = 1
  tween(b, 0.18, {v = 0}, "quadOut")
end

---------------------------------------------------------------- riepilogo

function Table:on_manoEnd(ev, done)
  local spd = self:speed()
  local m = self.mano
  self.selected = nil
  local rows = {}
  for p = 1, m.nPlayers do
    local s = ev.summary[p] or {}
    rows[#rows + 1] = {player = p, pred = s.pred or 0, tricks = s.tricks or 0, ok = s.pred == s.tricks}
  end
  self.summary = {rows = rows, pop = 0}
  tween(self.summary, 0.25 / spd, {pop = 1}, "backOut")
  -- chi sbaglia beve: le vite dei bot scendono subito dopo (on_botLives)
  local seats = Layout.seats(self:botCount())
  for _, r in ipairs(rows) do
    if r.player ~= 1 and not r.ok and fx() then
      local s = seats[r.player]
      fx():popText(I18n.t("endMano.sips", {n = math.abs(r.pred - r.tricks)}), s.x, s.y - 18, P.pinkLight, {big = false, dur = 1.3 / spd})
    end
  end
  self:after(1.2 / spd, function()
    local sm = self.summary
    if not sm then done(); return end
    tween(sm, 0.15 / spd, {pop = 0}, "quadIn", function()
      if self.summary == sm then self.summary = nil end
    end)
    done()
  end)
end

---------------------------------------------------------------- punteggio

function Table:on_score(ev, done)
  local spd = self:speed()
  local res = ev.result
  -- le carte catturate escono dal riquadro PRESE e si mettono in fila al centro
  local cards = {}
  for _, st in ipairs(res.steps) do
    if st.kind == "card" then cards[#cards + 1] = {card = st.card} end
  end
  local n = #cards
  local step = math.min(30, 220 / math.max(1, n))
  local ox, oy = self:winnerPos(1)
  for i, c in ipairs(cards) do
    c.x0, c.y0 = ox, oy
    c.tx, c.ty = 268 + (i - (n + 1) / 2) * step, 100
    c.r = ((i * 37) % 7 - 3) * 0.015
    c.t, c.dur = -(i - 1) * 0.04 / spd, 0.25 / spd
    c.jump = 0
  end
  self.scoreCards = cards
  self.cardCursor = 0
  self.chips, self.mult = 0, 0
  Sfx.resetTick()
  local lead = n > 0 and (0.25 + n * 0.04) / spd or 0.1 / spd
  self:after(lead, function()
    self.anim = ScoringAnim.play(res, function()
      local wait = self.anim and self.anim.skipped and 0.25 or 0.75
      self:after(wait / spd, function()
        self.scoreCards = nil
        done()
      end)
    end, {
      step = function(st) self:scoreStep(st) end,
      final = function(r, skipped) self:scoreFinal(r, skipped) end,
    }, spd)
  end)
end

function Table:scoreStep(st)
  local prevF = self.chips
  if st.kind == "base" then
    self:pulseBox("chips"); self:pulseBox("mult")
    Sfx.play("click")
  elseif st.kind == "card" then
    self.cardCursor = self.cardCursor + 1
    local c = self.scoreCards and self.scoreCards[self.cardCursor]
    if c then
      c.jump = 1
      tween(c, 0.3, {jump = 0}, "quadOut")
      if fx() then
        fx():popText("+" .. num(st.fiches - prevF), c.tx, c.ty - 30, CHIPS_LIGHT)
        fx():burst(c.tx, c.ty - 20, "spark", 4)
      end
    end
    self:pulseBox("chips")
    Sfx.play("tick")
  else  -- cardJoker o joker
    local i = st.jokerIndex
    self:bounceJoker(i)
    local s = Layout.jokerSlot(i)
    local txt, col = effectText(st.effect or {})
    if fx() then fx():popText(txt, s.x - 44, s.y + 4, col, {dur = 0.9}) end
    if st.kind == "cardJoker" and self.scoreCards then
      local c = self.scoreCards[self.cardCursor]
      if c then c.jump = 0.6; tween(c, 0.25, {jump = 0}, "quadOut") end
    end
    if st.effect and (st.effect.molt or st.effect.xmolt) then
      self:pulseBox("mult"); Sfx.play("molt")
    else
      self:pulseBox("chips"); Sfx.play("joker")
    end
  end
  self.chips, self.mult = st.fiches or self.chips, st.molt or self.mult
end

-- Colpo finale: il riquadro sbatte e il totale vola nei PUNTI.
function Table:scoreFinal(res, skipped)
  local spd = self:speed()
  self.chips, self.mult = res.fiches, res.molt
  local b = self.boxFx.slam
  b.v = 1
  tween(b, 0.45 / spd, {v = 0}, "elasticOut")
  local L = self:panelLayout()
  local digits = #tostring(math.floor(res.total))
  local function arrive()
    self.totalFly = nil
    self.shown.score = self.shown.score + res.total
    self:pulseBox("score")
    Sfx.play("coin")
    if fx() then
      fx():shake(math.min(5, 0.8 + digits * 0.6), 0.3)
      fx():burst(52, L.score + 24, "chip", 10 + digits * 3)
    end
  end
  if skipped then arrive(); return end
  Sfx.play("trick")
  self.totalFly = {value = res.total, t = 0, dur = 0.45 / spd,
    x0 = 52, y0 = L.box + 13, x1 = 52, y1 = L.score + 24, onArrive = arrive}
end

---------------------------------------------------------------- sbaglio e premi

function Table:on_miss(ev, done)
  local spd = self:speed()
  local lost = ev.livesLost or 0
  if ev.cancelled then
    if fx() then fx():popText(I18n.t("endMano.saved"), 268, 112, P.green, {dur = 1}) end
    Sfx.play("joker")
    self:after(0.9 / spd, done)
    return
  end
  local gap = 0.3 / spd
  for k = 1, lost do
    self:after((k - 1) * gap, function()
      local idx = self.shown.lives
      if idx >= 1 then
        local x, y = self:heartPos(idx)
        self.breaking[#self.breaking + 1] = {x = x, y = y, t = 0, dur = 0.7, fool = self.shown.matto and idx == 1}
        self.shown.lives = idx - 1
        if fx() then fx():burst(x + 7, y + 6, "spark", 6) end
      end
      Sfx.play("life")
      if fx() then fx():shake(2, 0.15) end
    end)
  end
  self:after(lost * gap + 0.05 / spd, function()
    self.shown.sorsi = self.shown.sorsi + lost
    if fx() then
      fx():popText(I18n.t("endMano.sipsBig", {n = lost}), 268, 116, P.red, {dur = 1.3})
      fx():shake(3.5, 0.35)
    end
    if (ev.coinsLost or 0) > 0 then
      self.shown.coins = self.shown.coins - ev.coinsLost
      local L = self:panelLayout()
      if fx() then fx():popText("-" .. ev.coinsLost .. " ¤", 31, L.coins - 6, P.gold, {dur = 1}) end
    end
  end)
  self:after(lost * gap + 1.0 / spd, done)
end

-- Vite perse dai bot: un cuore alla volta, insieme per tutti, mentre il tavolo
-- va avanti con i punti o con le vite del giocatore (done arriva subito).
function Table:on_botLives(ev, done)
  local spd, most, bots = self:speed(), 0, self.bots
  local gap, out = 0.28 / spd, false
  for _, r in ipairs(ev.rows) do most = math.max(most, r.lost); out = out or r.out end
  for k = 1, most do
    self:after((k - 1) * gap, function()
      for _, r in ipairs(ev.rows) do
        if r.lost >= k then
          bots[r.player].lives = math.max(0, bots[r.player].lives - 1)
          local x, y = self:seatPos(r.player)
          if fx() then fx():burst(x - 20, y + 6, "spark", 4) end
        end
      end
    end)
  end
  if out then
    self:after(most * gap, function()
      Sfx.play("boss")
      for _, r in ipairs(ev.rows) do
        local x, y = self:seatPos(r.player)
        if r.out and fx() then fx():popText(I18n.t("mp.out"), x, y - 6, P.red, {big = false, dur = 1.6 / spd}) end
      end
    end)
  end
  self.botsBusy = self.t + most * gap + (out and 1.0 or 0.2) / spd
  done()
end

-- Aspetta che le vite dei bot abbiano finito di cadere.
function Table:on_botLivesEnd(_, done)
  self:after(math.max(0, (self.botsBusy or 0) - self.t), done)
end

-- Vita del matto: i cuori tornano, con il cartello.
function Table:on_matto(ev, done)
  -- il tempo che la scritta dei sorsi se ne vada
  self:after(0.35, function()
    local names, me = {}, false
    for _, p in ipairs(ev.players) do
      names[#names + 1] = self:playerName(p)
      local x, y = self:seatPos(p)
      if p == 1 then
        me = true
        self.shown.lives, self.shown.matto = 1, true
        x, y = self:heartPos(1); x, y = x + 7, y + 6
      else
        self.bots[p].lives, self.bots[p].matto = 1, true
      end
      if fx() then fx():burst(x, y, "coin", 12) end
    end
    self:mattoBanner(names, me, done)
  end)
end

-- names: chi torna in gioco; me: c'è anche chi gioca qui.
function Table:mattoBanner(names, me, done)
  local key = #names > 1 and "matto.many" or me and "matto.you" or "matto.one"
  self:showBanner({title = I18n.t("matto.title"), note = I18n.t(key, {name = names[1], names = table.concat(names, ", ")}), icon = "matto"}, done)
end

-- Eliminati tutti i bot: se ne siedono altri.
function Table:on_tableWon(_, done)
  if fx() then fx():burst(268, 60, "coin", 24) end
  self:showBanner({title = I18n.t("tableWon.title"), note = I18n.t("tableWon.note")}, done)
end

-- Cartello al centro del tavolo: entra, si lascia leggere, esce.
function Table:showBanner(b, done)
  local spd = self:speed()
  b.pop, b.t = 0, self.t
  self.banner = b
  Sfx.play(b.icon and "joker" or "boss")
  tween(b, 0.4, {pop = 1}, "backOut")
  self:after(1.9 / spd, function()
    tween(b, 0.2, {pop = 0}, "quadIn", function() if self.banner == b then self.banner = nil end end)
  end)
  self:after(2.2 / spd, done)
end

function Table:drawBanner()
  local b = self.banner
  if not b or b.pop <= 0.01 then return end
  local lg, F = love.graphics, G.fonts
  local nk = math.min(1, 226 / F.small:getWidth(b.note))
  local w = math.max(150, F.big:getWidth(b.title) + 24, F.small:getWidth(b.note) * nk + 24)
  local top, h = b.icon and 62 or 88, b.icon and 92 or 46
  lg.push()
  lg.translate(268, 112); lg.scale(b.pop, b.pop); lg.translate(-268, -112)
  W.panel(268 - w / 2, top, w, h, b.icon and "gold" or "boss")
  if b.icon then
    local img = G.sprites[b.icon]
    local k = 44 / img:getWidth()
    lg.setColor(1, 1, 1, 1)
    lg.draw(img, 268, top + 28, math.sin((self.t - b.t) * 5) * 0.12, k, k, img:getWidth() / 2, img:getHeight() / 2)
  end
  W.text(b.title, 268, top + h - 38, {font = F.big, color = P.gold, align = "center"})
  lg.translate(268, top + h - 19 + (1 - nk) * 4); lg.scale(nk, nk)
  W.text(b.note, 0, 0, {font = F.small, color = P.cream, align = "center"})
  lg.pop()
end

function Table:on_reward(ev, done)
  local spd = self:speed()
  local r = ev.reward or {}
  self:bounceJoker(ev.jokerIndex)
  local s = Layout.jokerSlot(ev.jokerIndex)
  if r.coins then
    self.shown.coins = self.shown.coins + r.coins
    if fx() then
      fx():popText("+" .. r.coins .. " ¤", s.x - 40, s.y + 4, P.gold)
      fx():burst(s.x, s.y, "coin", 8)
    end
    Sfx.play("coin")
  end
  if r.lives then
    self.shown.lives = math.min(Config.maxLives, self.shown.lives + r.lives)
    if fx() then fx():popText("+" .. r.lives .. " ♥", s.x - 40, s.y + 4, P.red) end
    Sfx.play("joker")
  end
  self:after(0.6 / spd, done)
end

---------------------------------------------------------------- aggiornamento e input

function Table:updateEndMano(dt)
  if self.anim then
    self.anim:update(dt)
    if not self.anim:active() and not self.scoreCards then self.anim = nil end
  end
  if self.scoreCards then
    for _, c in ipairs(self.scoreCards) do c.t = c.t + dt end
  end
  local fl = self.totalFly
  if fl then
    fl.t = fl.t + dt
    if fl.t >= fl.dur then fl.onArrive() end
  end
  local i = 1
  while i <= #self.breaking do
    local h = self.breaking[i]
    h.t = h.t + dt
    if h.t >= h.dur then table.remove(self.breaking, i) else i = i + 1 end
  end
end

-- Un clic durante il conteggio lo porta alla fine.
function Table:skipEndMano()
  if self.anim and self.anim:active() then
    self.anim:skip()
    return true
  end
  return false
end

---------------------------------------------------------------- disegno

function Table:drawSummary()
  local sm = self.summary
  if not sm or sm.pop <= 0.01 then return end
  local F, lg = G.fonts, love.graphics
  local rows = sm.rows
  local rh = 11
  local w, h = 168, 22 + #rows * rh + 4
  local x, y = math.floor(268 - w / 2), math.floor(112 - h / 2)
  lg.push()
  lg.translate(268, 112); lg.scale(sm.pop, sm.pop); lg.translate(-268, -112)
  W.panel(x, y, w, h, "dark")
  W.text(I18n.t("endMano.title"), 268, y + 4, {font = F.small, color = P.gold, align = "center"})
  local cx = {x + 8, x + 100, x + 130, x + 156}
  W.text(I18n.t("table.pred"), cx[2], y + 13, {font = F.small, color = P.textDim, align = "center"})
  W.text(I18n.t("table.tricks"), cx[3], y + 13, {font = F.small, color = P.textDim, align = "center"})
  for i, r in ipairs(rows) do
    local ry = y + 22 + (i - 1) * rh
    if r.player == 1 then
      lg.setColor(P.gold[1], P.gold[2], P.gold[3], 0.15)
      lg.rectangle("fill", x + 4, ry - 1, w - 8, rh)
      lg.setColor(1, 1, 1, 1)
    end
    local name = self:playerName(r.player)
    W.text(name, cx[1], ry, {font = F.small, color = r.player == 1 and P.gold or P.cream})
    W.text(tostring(r.pred), cx[2], ry, {font = F.small, color = P.white, align = "center"})
    W.text(tostring(r.tricks), cx[3], ry, {font = F.small, color = P.white, align = "center"})
    W.text(r.ok and "✓" or "✗", cx[4], ry - 2, {font = F.big, color = r.ok and GREEN_LIGHT or P.red, align = "center"})
  end
  lg.pop()
end

function Table:drawScoreCards(drawCardImg)
  if not self.scoreCards then return end
  for _, c in ipairs(self.scoreCards) do
    if c.t > 0 then
      local k = Ease.backOut(clamp01(c.t / c.dur))
      local x = c.x0 + (c.tx - c.x0) * k
      local y = c.y0 + (c.ty - c.y0) * k - c.jump * 10
      local s = 0.5 + 0.35 * clamp01(c.t / c.dur) + c.jump * 0.1
      drawCardImg(G.sprites.card[c.card.id], x, y, c.r * (1 - c.jump), s)
    end
  end
end

-- Cuori che si spezzano: le due metà si aprono e cadono.
function Table:drawBreaking()
  local lg = love.graphics
  local S = G.sprites
  local img = S.heart
  local iw, ih, hs = img:getWidth(), img:getHeight(), W.HEART_K
  self.heartQuads = self.heartQuads or {
    love.graphics.newQuad(0, 0, iw / 2, ih, iw, ih),
    love.graphics.newQuad(iw / 2, 0, iw / 2, ih, iw, ih),
  }
  for _, h in ipairs(self.breaking) do
    local k = h.t / h.dur
    img = h.fool and S.heartFool or S.heart
    local a = 1 - clamp01((k - 0.5) / 0.5)
    local dx = 3 * Ease.quadOut(clamp01(k * 2))
    local dy = 30 * k * k
    lg.setColor(1, 1, 1, a)
    lg.draw(img, self.heartQuads[1], snap(h.x - dx + iw * hs / 4), snap(h.y + dy + ih * hs / 2), -0.6 * k, hs, hs, iw / 4, ih / 2)
    lg.draw(img, self.heartQuads[2], snap(h.x + dx + iw * hs * 0.75), snap(h.y + dy + ih * hs / 2), 0.6 * k, hs, hs, iw / 4, ih / 2)
  end
  lg.setColor(1, 1, 1, 1)
end

function Table:drawTotalFly()
  local fl = self.totalFly
  if not fl then return end
  local F = G.fonts
  local k = Ease.quadIn(clamp01(fl.t / fl.dur))
  local x = fl.x0 + (fl.x1 - fl.x0) * k
  local y = fl.y0 + (fl.y1 - fl.y0) * k - math.sin(math.pi * k) * 22
  local s = 1.6 - 0.6 * k
  local txt = Fmt.int(fl.value)
  local lg = love.graphics
  lg.push()
  lg.translate(snap(x), snap(y)); lg.scale(s, s)
  W.text(txt, 0, -7, {font = F.big, color = P.gold, align = "center"})
  lg.pop()
end

function Table:drawEndMano(drawCardImg)
  self:drawScoreCards(drawCardImg)
  self:drawSummary()
  self:drawBreaking()
  self:drawTotalFly()
end

end

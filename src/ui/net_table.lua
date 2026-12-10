-- Tavolo del multigiocatore: la scena del tavolo (carte, prese, gettoni e
-- animazioni sono gli stessi) con i posti occupati da persone. Cambiano il
-- pannello di sinistra (stanza e turno), la colonna di destra (vite di tutti
-- al posto dei jolly), la fine della mano e la fine della partita.
local P = require("src.gfx.palette")
local W = require("src.ui.widgets")
local I18n = require("src.i18n")
local Sfx = require("src.audio.sfx")
local Config = require("src.core.config")
local Scenes = require("src.ui.scenes")
local Layout = require("src.ui.table.layout")
local Table = require("src.ui.table.table")
local NetFlow = require("src.net.netflow")

-- Dal tavolo contro i bot si prendono solo i metodi: anche lui è una scena unica
-- e conserva il suo stato (pulsanti, scritte) quando lo si lascia a metà mano.
local NetTable = setmetatable({live = true}, {__index = function(_, k)
  local v = Table[k]
  if type(v) == "function" then return v end
end})

local COL_X, ROW_H = 433, 31

local function tween(obj, dur, target, ease, onDone)
  if G.tween then return G.tween:to(obj, dur, target, ease, onDone) end
  for k, v in pairs(target) do obj[k] = v end
  if onDone then onDone() end
end

-- Testo su una riga, rimpicciolito se più largo di maxw.
local function fitText(text, x, y, maxw, opts)
  local lg = love.graphics
  local k = math.min(1, maxw / math.max(1, opts.font:getWidth(text)))
  lg.push()
  lg.translate(x, y + (1 - k) * 4); lg.scale(k, k)
  W.text(text, 0, 0, opts)
  lg.pop()
end

---------------------------------------------------------------- stato

function NetTable:enter(params)
  local scene = self
  self.online = params.online or G.online
  self.people = {}          -- id → {name, avatar, here}; resta anche chi esce
  self.ids, self.livesShown, self.mattoShown, self.order = {}, {}, {}, {}
  self.result, self.banner, self.wasWaiting = nil, nil, false
  self:readMembers()
  -- quel che la scena del tavolo si aspetta da una partita contro i bot
  local rules = {}
  self.run = {nBots = 1, giro = 1, manoIndex = 1, lives = Config.startLives, score = 0, coins = 0, sorsi = 0, jokers = {},
    rules = function() rules.timer = scene.flow and scene.flow.limit; return rules end,
    isBossGiro = function() return false end,
    indovinoHint = function() return nil end,
    botName = function(_, p) return scene:nameOf(scene.ids[p]) end}
  Table.enter(self, {run = self.run, speed = params.speed})
  self.buttons = {
    W.button{x = 12, y = 246, w = 80, h = 14, tkey = "mp.menu", style = "ghost", onClick = function() self:openPause() end},
  }
  self.visButton = W.button{x = 10, y = 87, w = 84, h = 15, style = "secondary",
    labelFn = function() return I18n.t(self:isPublic() and "mp.public" or "mp.private") end,
    onClick = function() self.online:setPublic(not self:isPublic()) end}
  self.resultButton = W.button{x = 208, y = 208, w = 120, h = 18, tkey = "mp.back", style = "primary",
    onClick = function() self:backToRoom() end}
end

function NetTable:newFlow()
  local scene, o = self, self.online
  self.flow = NetFlow.new{me = o.me,
    -- mentre la tendina si chiude gli eventi restano in coda per chi viene dopo
    take = function() return Scenes.going and {} or o:takeEvents() end,
    send = function(msg) o:send(msg) end,
    onEvent = function(ev, done) scene:onEvent(ev, done) end}
  G.display.setTheme("normal")
end

function NetTable:isPublic()
  local r = self.online.room
  return r ~= nil and r.public
end

function NetTable:readMembers()
  local r = self.online.room
  if not r then return end
  for _, p in pairs(self.people) do p.here = false end
  for _, m in ipairs(r.members) do self.people[m.id] = {name = m.name, avatar = m.avatar, here = true} end
end

function NetTable:nameOf(id) local p = self.people[id]; return p and p.name or "?" end
function NetTable:imageOf(id) local p = self.people[id]; return G.sprites.bot[p and p.avatar or 1] end
function NetTable:botImage(p) return self:imageOf(self.ids[p]) end
function NetTable:playerName(p)
  if p == 1 and not self.flow.watching then return I18n.t("table.you") end
  return self:nameOf(self.ids[p])
end

-- Posti, vite e classifica della mano che comincia.
function NetTable:syncSeats()
  local f, r = self.flow, self.run
  self.ids, r.nBots = f.ids, #f.ids - 1
  r.giro, r.manoIndex = f.giro, f.index
  self.livesShown, self.mattoShown, self.order = {}, {}, {}
  for id in pairs(f.matto) do self.mattoShown[id] = true end
  for id, n in pairs(f.lives) do
    self.livesShown[id] = n
    self.order[#self.order + 1] = id
  end
  table.sort(self.order, function(a, b)
    local la, lb = self.livesShown[a], self.livesShown[b]
    if la ~= lb then return la > lb end
    return a < b
  end)
  r.lives = self.livesShown[self.online.me] or 0
end

function NetTable:resetMano(mano)
  if mano then self:syncSeats() end
  Table.resetMano(self, mano)
end

function NetTable:humanHidden()
  local m = self.mano
  return m ~= nil and (self.flow.watching or m.handSize == 1)
end

---------------------------------------------------------------- eventi

function NetTable:onEvent(ev, done)
  if ev.type == "snapshot" then self:resetMano(self.flow.mano)
  elseif not self.mano and self.flow.mano then self:syncSeats() end
  Table.onEvent(self, ev, done)
end

function NetTable:on_giroStart(ev, done)
  self.result = nil      -- chi guardava ancora i risultati passa alla partita nuova
  Table.on_giroStart(self, ev, done)
end

-- Entrato a partita in corso: il tavolo compare com'è.
function NetTable:on_snapshot(_, done)
  local m = self.mano
  self.dealt = self:totalCards()
  for i, c in ipairs(m.hands[1]) do
    local s = Layout.hand(#m.hands[1])[i]
    self.hand[i] = {card = c, arrived = true, lift = 0, tilt = 0, slot = i, x = s.x, y = s.y, r = s.r}
  end
  for p = 2, m.nPlayers do self.botCards[p] = #m.hands[p] end
  for p = 1, m.nPlayers do
    if m.predictions[p] then self.tokens[p] = {value = m.predictions[p], pop = 1} end
  end
  for i, pl in ipairs(m.trick.plays) do
    local s = Layout.trickSlot(m.nPlayers, i)
    self.trick[i] = {card = pl.card, player = pl.player, x0 = s.x, y0 = s.y, r0 = s.r, s0 = 1, tx = s.x, ty = s.y, tr = s.r, t = 1, dur = 0.25}
  end
  done()
end

-- Dove si vedono gli effetti di chi siede al posto p.
function NetTable:seatPos(p)
  if p == 1 then return 268, 178 end
  local s = Layout.seats(self.run.nBots)[p]
  return s.x, s.y
end

-- Vite perse a fine mano: un cuore alla volta, insieme per tutti.
function NetTable:on_lives(ev, done)
  local spd, most = self:speed(), 0
  local me = self.online.me
  for _, r in ipairs(ev.rows) do most = math.max(most, r.lost) end
  local gap = 0.28 / spd
  for k = 1, most do
    self:after((k - 1) * gap, function()
      for p, r in ipairs(ev.rows) do
        if r.lost >= k then
          local left = self.livesShown[r.id] or 1
          if r.id == me then
            local x, y = self:heartPos(left)
            self.breaking[#self.breaking + 1] = {x = x, y = y, t = 0, dur = 0.7, fool = self.mattoShown[me] and left == 1}
            if G.fx then G.fx:burst(x + 7, y + 6, "spark", 6); G.fx:shake(2, 0.15) end
            Sfx.play("life")
          elseif G.fx then
            local x, y = self:seatPos(p)
            G.fx:burst(x - 20, y + 6, "spark", 4)
          end
          self.livesShown[r.id] = math.max(0, left - 1)
        end
      end
    end)
  end
  self:after(most * gap + 0.05, function()
    local out = {}
    for _, id in ipairs(ev.out) do out[id] = true end
    for p, r in ipairs(ev.rows) do
      self.livesShown[r.id] = r.lives
      if out[r.id] and r.id == me then
        if G.fx then G.fx:popText(I18n.t("mp.youOut"), 268, 116, P.red, {dur = 1.8}); G.fx:shake(4, 0.4) end
        Sfx.play("boss")
      elseif out[r.id] and G.fx then
        local x, y = self:seatPos(p)
        G.fx:popText(I18n.t("mp.out"), x, y - 6, P.red, {big = false, dur = 1.6 / spd})
      end
    end
    self.run.lives = self.livesShown[me] or 0
    if ev.matto then self:showMatto(ev, done)
    elseif ev.tie then self:showBanner({title = I18n.t("mp.tie"), note = I18n.t("mp.tieNote")}, done)
    else self:after((most > 0 and 1.0 or 0.1) / spd, done) end
  end)
end

-- Chi ha appena avuto la vita del matto: cuore segnato, scintille e cartello.
function NetTable:showMatto(ev, done)
  local names, me = {}, false
  for _, id in ipairs(ev.matto) do
    self.mattoShown[id] = true
    names[#names + 1] = self:nameOf(id)
    me = me or id == self.online.me
  end
  for p, r in ipairs(ev.rows) do
    if self.mattoShown[r.id] and G.fx then
      local x, y = self:seatPos(p)
      if r.id == self.online.me then x, y = self:heartPos(1); x, y = x + 7, y + 6 end
      G.fx:burst(x, y, "coin", 10)
    end
  end
  local key = #names > 1 and "matto.many" or me and "matto.you" or "matto.one"
  self:showBanner({title = I18n.t("matto.title"), note = I18n.t(key, {name = names[1], names = table.concat(names, ", ")}), icon = "matto"}, done)
end

function NetTable:on_matchEnd(ev, done)
  local spd = self:speed()
  self:after(0.4 / spd, function()
    self.result = {winner = ev.winner, ranking = ev.ranking, pop = 0, t = 0}
    tween(self.result, 0.4, {pop = 1}, "backOut")
    Sfx.play(ev.winner == self.online.me and "coin" or "trick")
  end)
  -- il tempo di leggere, se chi ospita fa ripartire subito
  self:after(3 / spd, done)
end

---------------------------------------------------------------- aggiornamento

function NetTable:backToRoom()
  local r = self.online.room
  -- partita nuova già iniziata: si resta, sta per arrivare
  if r and r.state == "lobby" then Scenes.go("room") end
end

function NetTable:update(dt)
  self:readMembers()
  Table.update(self, dt)
  if not self.online.room then
    if not Scenes.going then Scenes.go("online") end
    return
  end
  local waiting = self.flow:waitingHuman() ~= nil
  if waiting and not self.wasWaiting then
    Sfx.play("joker", 1.25)
    if love.window and love.window.hasFocus and not love.window.hasFocus() then pcall(love.window.requestAttention, false) end
  end
  self.wasWaiting = waiting
  self.visButton.visible = self.online:isHost()
  self.visButton.style = self:isPublic() and "primary" or "secondary"
  W.updateButtons({self.visButton}, self.mouse.x, self.mouse.y)
  local res = self.result
  if res then
    res.t = res.t + dt
    W.updateButtons({self.resultButton}, self.mouse.x, self.mouse.y)
    self.nextBurst = (self.nextBurst or 0) - dt
    if self.nextBurst <= 0 and res.t < 3 and G.fx then
      self.nextBurst = 0.28
      G.fx:burst(150 + love.math.random() * 236, 40 + love.math.random() * 60, "coin", 10)
    end
  end
end

---------------------------------------------------------------- disegno

function NetTable:panelLayout()
  return {x = 10, w = 84, top = 11, topH = 27, code = 44, codeH = 38, vis = 87, lives = 108, livesH = W.livesHeight(5), sum = 141, sumH = 27,
    turn = 174, turnH = 44}
end

function NetTable:drawLeftPanel()
  local lg, F, run, L = love.graphics, G.fonts, self.run, self:panelLayout()
  local room, flow, m = self.online.room, self.flow, self.mano
  W.panel(4, 4, 96, 262, "dark")
  local half = L.w / 2 - 1.5
  W.stat(L.x, L.top, half, L.topH, I18n.t("table.giro"), tostring(run.giro))
  W.stat(L.x + half + 3, L.top, half, L.topH, I18n.t("table.mano"), math.max(1, run.manoIndex) .. "/5")
  W.stat(L.x, L.code, L.w, L.codeH, I18n.t("mp.room"), room and room.code or "-", {color = P.gold, scale = 1.5})
  if self.visButton.visible then
    W.drawButton(self.visButton)
  else
    W.text(I18n.t(self:isPublic() and "mp.public" or "mp.private"), 52, L.vis + 4, {font = F.small, color = P.textDim, align = "center"})
  end
  if flow.watching then
    W.well(L.x, L.lives, L.w, L.livesH)
    fitText(I18n.t("mp.watching"), 52, L.lives + 10, L.w - 6, {font = F.small, color = P.pinkLight, align = "center"})
  else
    W.lives(L.x, L.lives, L.w, I18n.t("mp.lives"), self.livesShown[self.online.me] or Config.startLives, 5,
      self.mattoShown[self.online.me])
  end
  -- somma delle previsioni su carte in mano: dice se la mano è "stretta"
  local sum = 0
  for _, tok in pairs(self.tokens) do sum = sum + tok.value end
  W.stat(L.x, L.sum, L.w, L.sumH, I18n.t("mp.sum"), m and (sum .. "/" .. m.handSize) or "-")
  W.well(L.x, L.turn, L.w, L.turnH)
  if m and m.turn then
    if m.turn == 1 and not flow.watching then
      fitText(I18n.t("table.yourTurn"), 52, L.turn + 12, L.w - 8, {font = F.small, color = P.gold, align = "center"})
    else
      W.text(I18n.t("mp.turn"), 52, L.turn + 5, {font = F.small, color = P.textDim, align = "center"})
      fitText(self:playerName(m.turn), 52, L.turn + 17, L.w - 8, {font = F.small, color = P.white, align = "center"})
    end
    if flow.left and flow.limit then
      local f = math.max(0, math.min(1, flow.left / flow.limit))
      lg.setColor(P.ink); W.roundRect(L.x + 8, L.turn + 32, L.w - 16, 5, 2.5)
      lg.setColor(flow.left < 5 and P.red or P.gold); W.roundRect(L.x + 8.5, L.turn + 32.5, (L.w - 17) * f, 4, 2)
      lg.setColor(1, 1, 1, 1)
    end
  end
  W.drawButtons(self.buttons)
end

-- Cuore piccolo con il numero di vite.
local function livesTag(x, y, n, matto)
  local lg, S = love.graphics, G.sprites
  lg.setColor(P.ink); W.roundRect(x - 10, y - 5.5, 20, 11)
  lg.setColor(P.panelLight); lg.rectangle("fill", x - 9, y - 4.5, 18, 9)
  lg.setColor(1, 1, 1, 1)
  lg.draw(n <= 0 and S.heartEmpty or matto and S.heartFool or S.heart, x - 8, y - S.heart:getHeight() * 0.45, 0, 0.9, 0.9)
  W.text(tostring(n), x + 5, W.textY(G.fonts.small, y - 4.5, 9), {font = G.fonts.small, color = P.white, align = "center"})
end

function NetTable:drawSeatName(p, x, y)
  local id = self.ids[p]
  local here = self.people[id] and self.people[id].here
  fitText(here and self:nameOf(id) or I18n.t("mp.gone"), x, y, 62, {font = G.fonts.small, color = here and P.cream or P.textDim, align = "center"})
  livesTag(x - 22, y - 9, self.livesShown[id] or 0, self.mattoShown[id])
end

-- Colonna di destra: tutti i giocatori della partita, dal più in salute.
function NetTable:drawJokers()
  local lg, F = love.graphics, G.fonts
  for i, id in ipairs(self.order) do
    local y = 8 + (i - 1) * ROW_H
    local n = self.livesShown[id] or 0
    W.panel(COL_X, y, 43, 28, id == self.online.me and "gold" or "dark")
    local a = n > 0 and 1 or 0.35
    lg.setColor(1, 1, 1, a)
    lg.draw(self:imageOf(id), COL_X + 3.5, y + 3.5, 0, 21 / 24, 21 / 24)
    if n > 0 then
      local S = G.sprites
      lg.draw(self.mattoShown[id] and S.heartFool or S.heart, COL_X + 33.5 - S.heart:getWidth() / 2, y + 4.5)
      W.text(tostring(n), COL_X + 33.5, y + 13, {font = F.big, color = P.white, align = "center"})
    else
      W.text("✗", COL_X + 33.5, y + 7, {font = F.big, color = P.red, align = "center"})
    end
    lg.setColor(1, 1, 1, 1)
  end
end

function NetTable:drawInfo()
  Table.drawInfo(self)
  -- chi guarda vede dal posto di un giocatore: si dice di chi è
  if self.flow.watching and self.mano then
    W.text(I18n.t("mp.handOf", {name = self:nameOf(self.ids[1])}), 268, 190, {font = G.fonts.small, color = P.cream, align = "center"})
  end
end

function NetTable:drawResult()
  local res = self.result
  if not res then return end
  local lg, F = love.graphics, G.fonts
  lg.setColor(0, 0, 0, 0.5 * math.min(1, res.t * 4)); lg.rectangle("fill", 100, 0, 380, 270)
  lg.push()
  lg.translate(268, 134); lg.scale(res.pop, res.pop); lg.translate(-268, -134)
  W.panel(150, 34, 236, 200, "gold")
  local title = res.winner == self.online.me and I18n.t("mp.youWin") or I18n.t("mp.winner", {name = self:nameOf(res.winner)})
  local k = W.fitScale(F.big, title, 212, 1.5)
  lg.push(); lg.translate(268, 46); lg.scale(k, k)
  W.text(title, 0, 0, {font = F.big, color = P.gold, align = "center"})
  lg.pop()
  lg.push(); lg.translate(268, 93); lg.scale(1.6, 1.6)
  W.portrait(self:imageOf(res.winner), 0, 0)
  lg.pop()
  W.text(I18n.t("mp.ranking"), 268, 122, {font = F.small, color = P.textDim, align = "center"})
  local two = #res.ranking > 4
  for i, id in ipairs(res.ranking) do
    local col, row = two and i > 4 and 1 or 0, (i - 1) % 4
    local x, y = (two and 162 or 214) + col * 110, 135 + row * 17
    W.well(x, y, 104, 15)
    lg.draw(self:imageOf(id), x + 17, y + 1, 0, 13 / 24, 13 / 24)
    W.text(tostring(i), x + 9, W.textY(F.small, y, 15), {font = F.small, color = i == 1 and P.gold or P.textDim, align = "center"})
    fitText(self:nameOf(id), x + 34, W.textY(F.small, y, 15), 66, {font = F.small, color = id == self.online.me and P.gold or P.white})
  end
  W.drawButton(self.resultButton)
  lg.pop()
end

function NetTable:drawTooltip()
  if self.result then return end
  local mx, my = self.mouse.x, self.mouse.y
  if self.visButton.visible and W.hit(self.visButton, mx, my) then
    return W.tooltip(I18n.t(self:isPublic() and "room.hintPublic" or "room.hintPrivate"), mx, my, {width = 150})
  end
  if mx >= COL_X then
    local id = self.order[math.floor((my - 8) / ROW_H) + 1]
    if id then return W.tooltip(self:nameOf(id), mx, my) end
  end
  Table.drawTooltip(self)
end

function NetTable:draw()
  Table.draw(self)
  self:drawResult()
end

---------------------------------------------------------------- input

function NetTable:press(x, y)
  if self.result then
    W.pressButtons({self.resultButton}, x, y)
    W.pressButtons(self.buttons, x, y)
    return
  end
  if W.pressButtons({self.visButton}, x, y) then return end
  Table.press(self, x, y)
end

function NetTable:openPause() Scenes.push("netMenu") end

function NetTable:key(k)
  if self.result and (k == "return" or k == "space") then return self:backToRoom() end
  Table.key(self, k)
end

return NetTable

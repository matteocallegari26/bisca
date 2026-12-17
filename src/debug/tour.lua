-- Tour degli screenshot: ogni tappa prepara una schermata, aspetta qualche
-- fotogramma e salva un PNG. Uso: lovec . --screenshot shots

local P = require("src.gfx.palette")
local I18n = require("src.i18n")

-- La parola dei sorsi nella lingua del tour (per riconoscere la scritta).
local function sipsWord() return (I18n.t("endMano.sipsBig", {n = ""}):gsub("^%+%s*", "")) end

local Tour = {steps = {}, active = false}

function Tour.add(name, setup)
  Tour.steps[#Tour.steps + 1] = {name = name, setup = setup}
end

local function ensureDir(dir)
  local f = io.open(dir .. "/.probe", "w")
  if f then
    f:close()
    os.remove(dir .. "/.probe")
    return
  end
  os.execute('mkdir "' .. dir:gsub("/", "\\") .. '" 2>nul')
end

-- Tappe del tour (i task successivi ne aggiungono altre qui).
function Tour.defineSteps()
  Tour.steps = {}

  Tour.add("00_display", function()
    G.debugDraw = function()
      love.graphics.setColor(1, 1, 1, 0.9)
      for x = 0, 480, 40 do love.graphics.rectangle("fill", x, 0, 1, 270) end
      for y = 0, 270, 40 do love.graphics.rectangle("fill", 0, y, 480, 1) end
      love.graphics.setColor(1, 1, 1, 1)
    end
    return 20
  end)

  Tour.add("01_font", function()
    local Font = require("src.gfx.font")
    local chars = Font.chars()
    G.debugDraw = function()
      love.graphics.setColor(0, 0, 0, 0.6)
      love.graphics.rectangle("fill", 4, 4, 472, 262)
      love.graphics.setColor(1, 1, 1, 1)
      local y = 8
      local function lines(font, per, lh)
        love.graphics.setFont(font)
        for i = 1, #chars, per do
          love.graphics.print(table.concat(chars, "", i, math.min(#chars, i + per - 1)), 10, y)
          y = y + lh
        end
      end
      lines(G.fonts.small, 52, 10)
      y = y + 6
      lines(G.fonts.big, 40, 13)
      y = y + 6
      local phrase = "Più sorsi per tutti! àèéìòù ×2 +15 ¤7"
      love.graphics.setFont(G.fonts.small)
      love.graphics.print(phrase, 10, y)
      love.graphics.setColor(P.gold)
      love.graphics.print("È già l'ultima mano: perché? ✓ ✗ … ♥5 (50%) <ok> = \"sì\"; fine.", 10, y + 11)
      love.graphics.setColor(1, 1, 1, 1)
      love.graphics.setFont(G.fonts.big)
      love.graphics.print(phrase, 10, y + 26)
      love.graphics.print("GIRO 3 - NUOVO RECORD! 1.250", 10, y + 42)
    end
    return 10
  end)

  Tour.add("02_sprites", function()
    local S = G.sprites
    G.debugDraw = function()
      for id = 1, 40 do
        local suit, rank = math.floor((id - 1) / 10) + 1, (id - 1) % 10 + 1
        love.graphics.draw(S.card[id], 6 + (rank - 1) * 35, 6 + (suit - 1) * 53)
      end
      love.graphics.draw(S.back, 362, 6)
      love.graphics.draw(S.heart, 400, 6); love.graphics.draw(S.heartEmpty, 411, 6); love.graphics.draw(S.coin, 422, 6)
      for s = 1, 4 do love.graphics.draw(S.suit[s], 400 + (s - 1) * 9, 18) end
      for i = 1, 5 do love.graphics.draw(S.logoLetters[i], 362 + (i - 1) * 20, 64, 0, 0.5, 0.5) end
    end
    return 10
  end)

  Tour.add("03_jokers", function()
    local S = G.sprites
    local defs = require("src.core.jokers").defs
    G.debugDraw = function()
      for i, def in ipairs(defs) do
        local col, row = (i - 1) % 11, math.floor((i - 1) / 11)
        love.graphics.draw(S.joker[def.id], 6 + col * 32, 6 + row * 44)
      end
      for i = 1, 7 do love.graphics.draw(S.bot[i], 6 + (i - 1) * 28, 100) end
      love.graphics.push()
      love.graphics.scale(2, 2)
      for i = 1, 7 do love.graphics.draw(S.bot[i], 3 + (i - 1) * 27, 66) end
      love.graphics.pop()
    end
    return 10
  end)

  -- titolo con l'animazione d'ingresso già finita, per le finestre sopra
  local function titleDone() G.scenes.switch("title"); G.scenes.current().t = 5 end
  Tour.add("09_lingua", function() G.scenes.switch("language", {first = true}); return 60 end)
  Tour.add("10_titolo", function() G.scenes.switch("title"); return 100 end)
  Tour.add("10c_lingua_menu", function()
    titleDone(); G.scenes.push("language")
    local sc = G.scenes.current()
    sc.buttons[2].hover = true
    return 40
  end)
  Tour.add("10b_record", function()
    titleDone(); G.scenes.current():openRecord(); return 70
  end)
  Tour.add("11_opzioni", function() titleDone(); G.scenes.push("options", {fromTitle = true}); return 70 end)
  Tour.add("12a_regole", function() titleDone(); G.scenes.push("rules", {page = 1}); return 70 end)
  Tour.add("12_regole", function() titleDone(); G.scenes.push("rules", {page = 2}); return 70 end)
  Tour.add("12d_regole", function() titleDone(); G.scenes.push("rules", {page = 3}); return 70 end)
  Tour.add("12b_regole", function() titleDone(); G.scenes.push("rules", {page = 4}); return 70 end)
  Tour.add("12c_regole", function() titleDone(); G.scenes.push("rules", {page = 5}); return 70 end)
  Tour.add("13_pausa", function()
    titleDone(); G.scenes.push("pause", {confirm = true}); return 70
  end)
  -- avviso di aggiornamento e finestra del trasferimento (1.4)
  Tour.add("14_aggiornamento", function() titleDone(); G.scenes.push("update", {version = "1.5"}); return 70 end)
  local function transfer()
    titleDone(); G.scenes.push("options", {fromTitle = true}); G.scenes.push("transfer")
    return G.scenes.current()
  end
  local function fakeSender(state)
    return {state = state or "waiting", code = "48210937", left = function() return 582 end, update = function() end, cancel = function() end}
  end
  Tour.add("15_trasferimento_scelta", function() transfer(); return 70 end)
  Tour.add("15b_invio", function() local sc = transfer(); sc.mode, sc.view, sc.sender = "send", "send", fakeSender(); return 70 end)
  Tour.add("15c_ricevi", function() local sc = transfer(); sc:showReceive(); sc.field:set("48210937"); return 70 end)
  Tour.add("15d_scaduto", function() local sc = transfer(); sc.mode = "send"; sc:fail("transfer.expired"); return 70 end)
  Tour.add("15e_fatto", function() local sc = transfer(); sc.view, sc.doneKey = "done", "transfer.sent"; return 70 end)
  Tour.add("15f_conferma", function() local sc = transfer(); sc.view = "confirm"; return 70 end)
  Tour.add("15g_non_risponde", function() local sc = transfer(); sc.mode = "receive"; sc:fail("transfer.noAnswer"); return 70 end)
  Tour.add("15h_bloccato", function() local sc = transfer(); sc.mode = "send"; sc:fail("transfer.locked"); return 70 end)

  local Run = require("src.core.run")
  local J = require("src.core.jokers")
  local W = require("src.ui.widgets")
  local Cards = require("src.core.cards")
  Tour.add("20_distribuzione", function()
    G.scenes.switch("table", {run = Run.new{seed = 42}, speed = 1}); return 75
  end)
  Tour.add("21_previsione", function()
    local run = Run.new{seed = 42}
    run.dealer = 2   -- il primo a prevedere è un bot, poi il giocatore
    G.scenes.switch("table", {run = run, speed = 4}); return 90
  end)
  Tour.add("22_tavolo_pieno", function()
    local run = Run.new{seed = 7}
    run.nBots, run.dealer = 7, 6
    run.jokers = {J.newInstance("indovino"), J.newInstance("baro"), J.newInstance("banchiere")}
    run.score, run.coins, run.lives, run.sorsi = 12480, 7, 4, 3
    G.scenes.switch("table", {run = run, speed = 4}); return 130
  end)

  local function tableScene() return G.scenes.current() end
  Tour.add("23_presa", function()
    G.scenes.switch("table", {run = Run.new{seed = 42}, speed = 2, autoHuman = true})
    return {max = 2400, done = function()
      for _, tc in ipairs(tableScene().trick) do
        if tc.flash and tc.flash > 0.08 and tc.flash < 0.25 then return true end
      end
      return false
    end}
  end)
  Tour.add("24_fronte", function()
    G.scenes.switch("table", {run = Run.new{seed = 42}, speed = 4, autoHuman = true})
    return {max = 6000, done = function()
      local sc = tableScene()
      local m = sc.mano
      if not m or m.handSize ~= 1 or sc:dealing() then return false end
      local n = 0
      for _, tok in pairs(sc.tokens) do if tok.pop >= 0.99 then n = n + 1 end end
      return n >= 2
    end}
  end)
  -- parlo per ultimo: con più carte un numero è spento, con una sola la scelta è obbligata
  local function speakLast(run, mano)
    run.nBots, run.dealer = 4, 5
    run.startGiro = function(r) local i = Run.startGiro(r); r.manoIndex = mano - 1; return i end
    G.scenes.switch("table", {run = run, speed = 4})
    local since
    return {max = 2000, done = function()
      local sc = tableScene()
      if sc.predictButtons and not since then since = sc.t end
      return since and sc.t - since > (mano == 5 and 0.1 or 0.5)
    end}
  end
  Tour.add("24b_ultimo", function() return speakLast(Run.new{seed = 42}, 1) end)
  Tour.add("24c_ultimo_una", function()
    local run = Run.new{seed = 42}
    run.jokers = {J.newInstance("indovino")}
    return speakLast(run, 5)
  end)
  -- Asso di Denari in mano mia: i due tasti, la scelta sulla presa, la mano da una carta
  local function ace(size, choose, nBots)
    local run = require("src.debug.deals").ace(Run.new{seed = 42}, 1)
    run.nBots = nBots or 3
    run.startGiro = function(r) local i = Run.startGiro(r); r.manoIndex = 5 - size; return i end
    G.scenes.switch("table", {run = run, speed = 2})
    local since
    return {max = 3000, done = function()
      local sc = tableScene()
      for _, b in ipairs(sc.predictButtons or {}) do if b.enabled then W.click(b); break end end
      if sc.flow:waitingHuman() == "play" and size > 1 and not sc.choice then
        for _, v in ipairs(sc.hand) do if Cards.isChoice(v.card) then sc:throwCard(v) end end
      end
      if sc.choice and choose == nil then return sc.choice.t > 0.6 end
      if sc.choice and sc.choice.t > 0.3 then sc:chooseAce(choose) end
      for _, tc in ipairs(sc.trick) do
        if tc.high ~= nil and tc.t > tc.dur + 0.25 then since = since or sc.t end
      end
      return since ~= nil
    end}
  end
  Tour.add("24d_asso", function() return ace(5) end)
  Tour.add("24e_asso_alto", function() return ace(5, true) end)
  Tour.add("24f_asso_basso", function() return ace(4, false, 7) end)
  Tour.add("24g_asso_una", function() return ace(1) end)
  Tour.add("25_baro", function()
    local run = Run.new{seed = 42}
    run.jokers = {J.newInstance("baro")}
    G.scenes.switch("table", {run = run, speed = 4})
    local shown = 0
    return {max = 900, done = function()
      local sc = tableScene()
      if sc.flow:waitingHuman() == "predict" and not sc.revealed[3] then sc:useBaro(3) end
      if sc.revealed[3] then shown = shown + 1 end
      return shown > 20
    end}
  end)
  Tour.add("26_auto", function()
    G.scenes.switch("table", {run = Run.new{seed = 3}, speed = 4, autoHuman = true})
    return {max = 9000, done = function()
      local sc = tableScene()
      return sc == G.scenes.registry.giroEnd or (sc.girosCompleted or 0) >= 1
    end}
  end)

  Tour.add("29_riepilogo", function()
    G.scenes.switch("table", {run = Run.new{seed = 42}, speed = 2, autoHuman = true})
    return {max = 3000, done = function()
      local sm = tableScene().summary
      return sm ~= nil and sm.pop > 0.999
    end}
  end)
  Tour.add("30_punteggio", function()
    local run = Run.new{seed = 42}
    run.jokers = {J.newInstance("tesoriere"), J.newInstance("serie"), J.newInstance("collezionista")}
    G.scenes.switch("table", {run = run, speed = 2, autoHuman = true})
    local hold
    return {max = 9000, done = function()
      local sc = tableScene()
      local a = sc.anim
      if not hold and a and a:active() and sc.scoreCards and #sc.scoreCards >= 2 and a.plan[a.next - 1] and a.plan[a.next - 1].step.kind == "joker" then hold = 6 end
      if hold then hold = hold - 1 end
      return hold ~= nil and hold <= 0
    end}
  end)
  Tour.add("31_sorsi", function()
    G.scenes.switch("table", {run = Run.new{seed = 5}, speed = 2, autoHuman = true})
    return {max = 9000, done = function()
      for _, t in ipairs(G.fx.texts) do
        if t.text:find(sipsWord(), 1, true) and t.t > 0.12 then return true end
      end
      return false
    end}
  end)
  local function bannerUp(sc) return sc.banner and sc.banner.icon and sc.banner.pop > 0.999 and sc.t - sc.banner.t > 0.4 end
  Tour.add("32_matto", function()
    local run = Run.new{seed = 5}
    run.lives = 1
    G.scenes.switch("table", {run = run, speed = 1.5, autoHuman = true})
    return {max = 9000, done = function() return bannerUp(tableScene()) end}
  end)
  Tour.add("33_matto_rovescio", function()
    local run = Run.new{seed = 7}
    run.nBots, run.dealer, run.lives, run.mattoUsed, run.giro = 7, 1, 2, true, 2
    run.startGiro = function(r) local i = Run.startGiro(r); r.boss = require("src.core.bosses").byId.rovescio; i.boss = r.boss; return i end
    G.scenes.switch("table", {run = run, speed = 4})
    return {max = 2000, done = function()
      local sc = tableScene()
      if sc.flow:waitingHuman() ~= "predict" or sc:dealing() then return false end
      sc:pointer(130, 220)
      return true
    end}
  end)
  -- mano chiusa d'ufficio: quanto sbaglia ogni posto
  local function force(run, nBots, matto, preds, done, speed)
    run.nBots, run.mattoUsed = nBots, matto
    G.scenes.switch("table", {run = run, speed = speed or 2, autoHuman = true})
    local forced
    return {max = 9000, done = function()
      local sc = tableScene()
      local m = sc.flow.mano
      if not forced and sc.mano and not sc:dealing() and m.phase == "play" then
        forced, m.phase, m.turn = m, "done", nil
        for q = 1, m.nPlayers do m.predictions[q], m.tricksWon[q] = preds[q] or 0, 0 end
      end
      return forced and done(sc, forced)
    end}
  end
  local function popped(text) for _, x in ipairs(G.fx.texts) do if x.t > 0.3 and x.text == text then return true end end return false end
  Tour.add("34_bot_eliminato", function()
    return force(Run.new{seed = 8}, 7, true, {0, 2, 5, 0, 1, 5, 0, 3}, function() return popped(I18n.t("mp.out")) end, 1.5)
  end)
  Tour.add("35_bot_matto", function()
    return force(Run.new{seed = 8}, 5, false, {0, 0, 1, 5, 0, 5}, function(sc) return bannerUp(sc) end)
  end)
  Tour.add("36_tavolo_ripulito", function()
    return force(Run.new{seed = 8}, 3, true, {0, 5, 5, 5}, function(sc) return sc.banner and sc.banner.pop > 0.999 and sc.t - sc.banner.t > 0.4 end)
  end)
  Tour.add("37_testa_a_testa", function()
    return force(Run.new{seed = 8}, 3, true, {0, 5, 2, 5}, function(sc, m) return sc.mano ~= m and not sc:dealing() and #sc.trick == 2 end)
  end)
  local Bosses = require("src.core.bosses")
  local Save = require("src.save")
  Tour.add("40_boss", function()
    local run = Run.new{seed = 11}
    run.giro = 2
    G.scenes.switch("table", {run = run, speed = 1})
    local hold
    return {max = 600, done = function()
      local it = tableScene().intro
      if not hold and it and it.sign > 0.98 then hold = 12 end
      if hold then hold = hold - 1 end
      return hold ~= nil and hold <= 0
    end}
  end)
  Tour.add("41_fine_giro", function()
    local run = Run.new{seed = 12}
    run.giro, run.boss, run.hitsThisGiro, run.coins = 3, Bosses.byId.nebbia, 3, 12
    local b = run:endGiro()
    G.scenes.switch("giroEnd", {run = run, breakdown = b})
    local hold
    return {max = 600, done = function()
      local sc = G.scenes.current()
      if not hold and sc.continueButton.visible then hold = 20 end
      if hold then hold = hold - 1 end
      return hold ~= nil and hold <= 0
    end}
  end)
  Tour.add("42_negozio", function()
    local run = Run.new{seed = 13}
    run.giro, run.coins, run.lives, run.score = 2, 11, 3, 1840
    run.jokers = {J.newInstance("tesoriere"), J.newInstance("baro"), J.newInstance("serie")}
    G.scenes.switch("shop", {run = run})
    local sc = G.scenes.current()
    local s = require("src.ui.table.layout").jokerSlot(2)
    sc:pointer(s.x, s.y)
    return 60
  end)
  Tour.add("43_continua", function()
    local run = Run.new{seed = 14}
    run.giro, run.coins = 4, 9
    run.jokers = {J.newInstance("ritrattista"), J.newInstance("avido"), J.newInstance("cappotto")}
    run:openShop()
    local offers = {}
    for i, o in ipairs(run.shop.offers) do offers[i] = o end
    assert(Save.write("run", run:serialize()), "43_continua: salvataggio non scritto")
    G.scenes.switch("title")
    local clicked, frames = false, 0
    return {max = 400, done = function()
      frames = frames + 1
      local sc = G.scenes.current()
      if not clicked then
        local btn
        for _, b in ipairs(sc.buttons or {}) do if b.tkey == "title.continue" then btn = b end end
        if not (btn and btn.visible) then error("43_continua: Continua non visibile nel titolo") end
        require("src.ui.widgets").click(btn)
        clicked = true
        return false
      end
      if sc == G.scenes.registry.shop and not G.scenes.going then
        local got = {}
        for i, inst in ipairs(sc.run.jokers) do got[i] = inst.id end
        if table.concat(got, ",") ~= "ritrattista,avido,cappotto" then error("43_continua: jolly diversi: " .. table.concat(got, ",")) end
        for i = 1, #offers do
          if sc.run.shop.offers[i] ~= offers[i] then error("43_continua: offerte del negozio diverse") end
        end
        if sc.run.giro ~= 4 or sc.run.coins ~= 9 then error("43_continua: giro o monete diversi") end
        print("43_continua: ok (negozio con gli stessi jolly)")
        return true
      end
      if frames > 300 then error("43_continua: Continua non porta al negozio") end
      return false
    end}
  end)
  Tour.add("44_jolly_ladro", function()
    local run = Run.new{seed = 15}
    run.giro, run.bossQueue = 2, {"ladro"}
    local serie = J.newInstance("serie"); serie.state.streak = 3
    local coll = J.newInstance("collezionista"); coll.state.bonus = 12
    run.jokers = {J.newInstance("avido"), serie, coll}
    G.scenes.switch("table", {run = run, speed = 1})
    local hold
    return {max = 900, done = function()
      local sc = tableScene()
      if not hold and not sc.intro and sc.mano and sc.mano.phase == "predict" then
        local s = require("src.ui.table.layout").jokerSlot(1)
        sc:pointer(s.x, s.y)
        hold = 20
      end
      if hold then hold = hold - 1 end
      return hold ~= nil and hold <= 0
    end}
  end)
  -- multigiocatore: stanze finte (src/debug/fake_online.lua)
  local Fake = require("src.debug.fake_online")
  local function menuRooms(o, list)
    o.leaving, o.room, o.update = nil, nil, function() end
    o.rooms = list
    return o
  end
  Tour.add("60_mp_menu", function()
    local o = menuRooms(Fake.new{n = 1}, {
      {code = "KRTVA", name = "Ornella", n = 5, max = 8, state = "lobby"}, {code = "BQMZE", name = "Gino", n = 2, max = 8, state = "lobby"},
      {code = "WXYPL", name = "Conte Max", n = 8, max = 8, state = "lobby"}, {code = "FTRSA", name = "Zia Pina", n = 4, max = 8, state = "game"}})
    o.mode = "lan"
    G.scenes.switch("online", {online = o})
    return 40
  end)
  Tour.add("61_mp_internet", function()
    local o = menuRooms(Fake.new{n = 1}, {})
    o.client, o.error, o.server = nil, "net.noServer", "gioco.esempio.it"
    G.scenes.switch("online", {online = o})
    local m = G.scenes.current()
    m.serverField.value, m.codeField.value, m.codeField.focus = "gioco.esempio.it", "KRT", true
    return 40
  end)
  Tour.add("61b_mp_vecchia", function()
    local Latest = require("src.net.latest")
    G.scenes.switch("online", {online = menuRooms(Fake.new{n = 1}, {})})
    Latest.state, Latest.version = "old", "1.10"
    return {max = 60, done = function(n) return G.scenes.current().t > 0.5 end}
  end)
  Tour.add("61c_mp_senza_rete", function()
    local Latest = require("src.net.latest")
    Latest.state, Latest.version = "unknown", nil
    G.scenes.switch("online", {online = menuRooms(Fake.new{n = 1}, {})})
    return 40
  end)
  Tour.add("62_mp_stanza", function()
    require("src.net.latest").state = "idle"
    G.online = Fake.new{n = 6, seed = 4}
    G.online:update(0)
    G.scenes.switch("room")
    return 40
  end)
  Tour.add("63_mp_ospite", function()
    G.online = Fake.new{n = 2, seed = 9, host = 2, public = false}
    G.online:update(0)
    G.scenes.switch("room")
    return 40
  end)
  local function netTable(o, lives, params)
    G.online = o
    o:update(0)
    o:startMatch(lives)
    o:update(0)
    G.scenes.switch("netTable", params or {speed = 2})
    return G.scenes.current()
  end
  Tour.add("64_mp_tavolo", function()
    local o = Fake.new{n = 8, seed = 12, delay = 0.35}
    local t = netTable(o, {[1] = 4, [3] = 2, [5] = 1, [7] = 3})
    return {max = 4000, done = function()
      if t.flow:waitingHuman() == "predict" then t.flow:predict(1) end
      return t.flow:waitingHuman() == "play" and #t.trick >= 2
    end}
  end)
  Tour.add("65_mp_fronte", function()
    local o = Fake.new{n = 5, seed = 12, delay = 0.2}
    o.autoMe = true
    local t = netTable(o, nil, {speed = 4})
    return {max = 20000, done = function()
      local m = t.mano
      return m and m.handSize == 1 and not t:dealing() and m.predictions[2] ~= nil and m.predictions[3] ~= nil
    end}
  end)
  Tour.add("66_mp_vite", function()
    local o = Fake.new{n = 6, seed = 12, delay = 0.2}
    o.autoMe = true
    local t = netTable(o, {[1] = 1, [2] = 1, [3] = 1, [4] = 1, [5] = 1, [6] = 1}, {speed = 2})
    return {max = 9000, done = function()
      for _, x in ipairs(G.fx.texts) do if x.t > 0.3 and x.text == I18n.t("mp.out") then return true end end
      return t.result ~= nil
    end}
  end)
  Tour.add("66b_mp_matto", function()
    local o = Fake.new{n = 8, seed = 12, delay = 0.2}
    o.autoMe = true
    local t = netTable(o, {[3] = 1, [6] = 1}, {speed = 1.5})
    return {max = 20000, done = function() return bannerUp(t) end}
  end)
  Tour.add("66c_mp_uno", function()
    local o = Fake.new{n = 8, seed = 12, delay = 0.2}
    o.autoMe = true
    local t = netTable(o, {[3] = 1, [1] = 1}, {speed = 4})
    return {max = 30000, done = function()
      local m = t.mano
      return m and next(t.mattoShown) and m.handSize == 1 and not t:dealing() and m.predictions[2] ~= nil and m.predictions[3] ~= nil
    end}
  end)
  Tour.add("67_mp_guarda", function()
    local o = Fake.new{n = 5, seed = 21, delay = 0.6, host = 2, watch = true}
    local t = netTable(o, {[4] = 2})
    return {max = 4000, done = function() return t.mano and #t.trick >= 3 end}
  end)
  Tour.add("68_mp_risultati", function()
    local o = Fake.new{n = 8, seed = 3, delay = 0.1}
    local t = netTable(o)
    t:onEvent({type = "matchEnd", winner = 1, ranking = {1, 4, 2, 8, 3, 5, 7, 6}}, function() end)
    return {max = 900, done = function() return t.result and t.result.pop > 0.999 and t.result.t > 1 end}
  end)
  Tour.add("69_mp_menu", function()
    local o = Fake.new{n = 4, seed = 3, delay = 0.4}
    netTable(o)
    o.mode = "lan"
    G.scenes.push("netMenu", {confirm = true})
    return 60
  end)

  Tour.add("50_fine_partita", function()
    Save.remove("record")
    local run = Run.new{seed = 1234}
    run.score, run.giro, run.sorsi, run.lives = 48210, 7, 23, 0
    G.scenes.switch("gameOver", {run = run})
    local hold
    return {max = 600, done = function()
      local sc = G.scenes.current()
      if not hold and sc.banner.pop > 0.98 then hold = 12 end
      if hold then hold = hold - 1 end
      return hold ~= nil and hold <= 0
    end}
  end)
  -- Partita intera da sola: a 4×, seme 7, passando dal negozio (compra il
  -- primo jolly che può permettersi) fino alla fine partita.
  Tour.add("51_partita_intera", function()
    local W = require("src.ui.widgets")
    G.autoplay = {speed = 4}
    G.scenes.switch("table", {run = Run.new{seed = 7}})
    local frames, shopGiro, bought, giros = 0, nil, false, 0
    return {max = 400000, done = function()
      frames = frames + 1
      if frames > 350000 then error("51_partita_intera: la partita non finisce") end
      local sc = G.scenes.current()
      if G.scenes.going then return false end
      if sc == G.scenes.registry.giroEnd then
        if sc.continueButton.visible then W.click(sc.continueButton) elseif not sc.finished then sc:press(0, 0) end
      elseif sc == G.scenes.registry.shop then
        if shopGiro ~= sc.run.giro then shopGiro, bought = sc.run.giro, false; giros = giros + 1 end
        if not bought then
          if not sc:offersReady() then return false end   -- le offerte stanno comparendo
          bought = true
          for i, b in ipairs(sc.buyButtons) do
            if b.visible and b.enabled then sc:buy(i); break end
          end
        elseif not sc.flying then
          sc:nextGiro()
        end
      elseif sc == G.scenes.registry.gameOver then
        if sc.score.done and not sc.tourHold then sc.tourHold = 25 end
        if sc.tourHold then sc.tourHold = sc.tourHold - 1 end
        if sc.tourHold and sc.tourHold <= 0 then
          print(string.format("51_partita_intera: ok (giro %d, punti %d, negozi %d, jolly %d)",
            sc.run.giro, sc.run.score, giros, #sc.run.jokers))
          G.autoplay = nil
          return true
        end
      end
      return false
    end}
  end)
  if Tour.extraSteps then Tour.extraSteps(Tour.add) end
end

function Tour.run(dir, only)
  -- i salvataggi del tour non toccano quelli del giocatore
  require("src.save").prefix = "tour-"
  Tour.dir = dir or "shots"
  ensureDir(Tour.dir)
  Tour.defineSteps()
  if only then
    local keep = {}
    for _, s in ipairs(Tour.steps) do
      for _, n in ipairs(only) do
        if s.name:sub(1, #n) == n then keep[#keep + 1] = s; break end
      end
    end
    Tour.steps = keep
  end
  Tour.idx = 0
  Tour.active = true
  Tour.next()
end

function Tour.next()
  Tour.idx = Tour.idx + 1
  G.debugDraw = nil
  if G.scenes then G.scenes.clear() end
  G.autoplay = nil
  -- particelle e scritte della tappa prima non devono finire nello screenshot dopo
  if G.fx then G.fx = require("src.gfx.fx").new() end
  if Tour.idx > #Tour.steps then
    print("Tour completato: " .. #Tour.steps .. " screenshot in " .. Tour.dir)
    Tour.active = false
    -- testi dei pulsanti più larghi del pulsante: il giro fallisce
    local long = {}
    for label in pairs(G.overflow or {}) do long[#long + 1] = label end
    table.sort(long)
    for _, label in ipairs(long) do print("TESTO TROPPO LUNGO [" .. I18n.current .. "]: " .. label) end
    love.event.quit(#long > 0 and 1 or 0)
    return
  end
  local step = Tour.steps[Tour.idx]
  -- setup restituisce i fotogrammi da attendere, oppure {max = N, done = fn}:
  -- lo screenshot scatta appena done() è vero (o dopo N fotogrammi).
  local r = step.setup()
  Tour.waitUntil = nil
  if type(r) == "table" then Tour.frames, Tour.waitUntil = r.max, r.done else Tour.frames = r or 30 end
  Tour.capturing = false
  Tour.pendingNext = false
end

function Tour.update()
  if not Tour.active then return end
  if Tour.pendingNext then
    Tour.next()
    return
  end
  if Tour.capturing then return end
  Tour.frames = Tour.frames - 1
  if Tour.waitUntil and Tour.waitUntil() then Tour.frames = 0 end
  if Tour.frames <= 0 then
    Tour.capturing = true
    local name = Tour.steps[Tour.idx].name
    love.graphics.captureScreenshot(function(img)
      local data = img:encode("png"):getString()
      local f = assert(io.open(Tour.dir .. "/" .. name .. ".png", "wb"))
      f:write(data)
      f:close()
      print("screenshot: " .. name)
      Tour.pendingNext = true
    end)
  end
end

return Tour

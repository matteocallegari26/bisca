-- Prova del multigiocatore con più copie vere del gioco: ognuna preme i
-- pulsanti da sola e scrive cosa succede. Esce con 0 se la partita arriva in
-- fondo per tutti. Le previsioni sono esagerate apposta, così finisce presto.
local W = require("src.ui.widgets")
local Scenes = require("src.ui.scenes")

local NetPlay = {}
local LIMIT = 240

local function say(...) print(string.format("[%s %5.1f]", NetPlay.name, NetPlay.t), ...) end

function NetPlay.run(a)
  io.stdout:setvbuf("no")
  require("src.save").prefix = "netplay-" .. math.floor(love.timer.getTime() * 1000) .. "-"
  NetPlay.t, NetPlay.role, NetPlay.want = 0, a.role, a.role == "host" and (tonumber(a.arg) or 2) or nil
  NetPlay.code = a.role == "join" and a.arg ~= "" and a.arg or nil
  NetPlay.name = a.role == "host" and "Oste" or "Ospite" .. math.floor(love.timer.getTime() * 1000) % 100
  local S = G.settings
  S.save = function() end     -- la prova non lascia file
  S.values.name, S.values.speed, S.values.volume = NetPlay.name, 4, 0
  S.values.netMode, S.values.server = a.address and "net" or "lan", a.address or ""
  Scenes.switch("online")
end

local function finish(code, why)
  say(why)
  if G.online then G.online:close(); G.online = nil end
  os.exit(code)
end

local step = {}

function step.online(sc, o)
  if o.left then return finish(1, "FUORI: " .. o.left) end
  if o.busy or NetPlay.asked and NetPlay.t - NetPlay.asked < 5 then return end
  if o.error then say("errore", o.error) end
  if NetPlay.role == "host" then
    if o.mode == "net" and not (o.client and o.client.state == "ready") then return end
    say("creo la stanza"); W.click(sc.createButton)
  elseif NetPlay.code then
    sc.codeField:set(NetPlay.code); sc:update(0); say("entro con il codice"); W.click(sc.joinButton)
  elseif o.rooms[1] then
    say("in lista:", o.rooms[1].code, o.rooms[1].name, o.rooms[1].n .. "/" .. o.rooms[1].max); W.click(sc.rowButtons[1])
  else
    return
  end
  NetPlay.asked = NetPlay.t
end

function step.room(sc, o)
  if not o.room then return end
  if NetPlay.over then
    NetPlay.back = NetPlay.back or NetPlay.t
    -- chi ospita esce per ultimo
    if NetPlay.t - NetPlay.back > (NetPlay.role == "host" and 4 or 1) then finish(0, "OK: tornato in stanza, esco") end
    return
  end
  local n = #o.room.members
  if n ~= NetPlay.seen then NetPlay.seen = n; say("stanza", o.room.code, n .. " giocatori") end
  if NetPlay.role == "host" and n >= NetPlay.want and not NetPlay.started then
    NetPlay.started = true; sc:update(0); say("inizio"); W.click(sc.startButton)
  end
end

function step.netTable(sc, o)
  local w = sc.flow and sc.flow:waitingHuman()
  if w == "predict" and sc.predictButtons then
    local l = sc.predictButtons
    W.click(l[love.math.random(1, 3) == 1 and 1 or #l])
  elseif w == "play" and sc.choice then
    local i = love.math.random(1, 2)
    if sc.choice.t > 0.3 then say("asso di denari", i == 1 and "più bassa" or "più alta", sc.mano.handSize .. " carte"); W.click(sc.choice.buttons[i]) end
  elseif w == "play" and #sc.hand > 1 then
    sc:clickHand(sc.hand[love.math.random(1, #sc.hand)])
  end
  for _, tc in ipairs(sc.trick) do
    if tc.high ~= nil and not tc.said then tc.said = true; say("asso visto:", sc:playerName(tc.player), tc.high and "più alta" or "più bassa") end
  end
  local key = sc.mano and (sc.run.giro .. "." .. sc.run.manoIndex)
  if key and key ~= NetPlay.hand then
    NetPlay.hand = key
    -- a metà partita chi ospita cambia pubblica/privata
    if NetPlay.role == "host" and sc.run.manoIndex == 2 then W.click(sc.visButton) end
    local l = {}
    for _, id in ipairs(sc.order) do l[#l + 1] = sc:nameOf(id) .. "=" .. sc.livesShown[id] end
    say("mano", key, o.room and (o.room.public and "pubblica" or "privata"), table.concat(l, " "), love.timer.getFPS() .. " fps", sc.flow.watching and "(guardo)" or "")
  end
  if sc.banner and sc.banner ~= NetPlay.banner then NetPlay.banner = sc.banner; say("cartello", sc.banner.title, sc.banner.note) end
  if sc.result and not NetPlay.over then
    NetPlay.over = true
    say("VINCE", sc:nameOf(sc.result.winner), "su", #sc.result.ranking)
  end
  if sc.result and sc.result.t > 1 then sc:backToRoom() end
end

function NetPlay.update(dt)
  NetPlay.t = NetPlay.t + dt
  local sc = Scenes.current()
  if NetPlay.t > LIMIT then finish(1, "TEMPO SCADUTO in " .. tostring(sc and sc.name)) end
  if Scenes.going or not sc or not G.online then return end
  if step[sc.name] then step[sc.name](sc, G.online) end
end

return NetPlay

-- Finestra "Trasferisci dati": scelta, invio, ricezione, errori con Esci e Riprova.
local T = require("tests.runner"); local Scenes = require("src.ui.scenes"); local Transfer = require("src.net.transfer")
local LocalIP = require("src.net.localip"); local I18n = require("src.i18n"); local Save = require("src.save")
local UI = require("src.ui.transfer"); local Options = require("src.ui.options"); local Title = require("src.ui.title")
local function scene(mod, params) local s = setmetatable({}, {__index = mod}); s:enter(params); return s end
local function tkeys(list) local out = {}; for i, b in ipairs(list) do out[i] = b.tkey end; return out end
-- chi invia finto: niente rete, codici in fila
local function fakeSenders(codes)
  local made = {}
  local orig = Transfer.sender
  Transfer.sender = function()
    local s = {state = "waiting", code = codes[#made + 1], cancelled = false}
    function s:update() end
    function s:left() return 600 end
    function s:cancel() self.cancelled = true end
    made[#made + 1] = s
    return s
  end
  return made, function() Transfer.sender = orig end
end
T.describe("finestra Trasferisci dati", function()
T.it("Trasferisci dati c'è solo nelle Opzioni aperte dal titolo", function()
  local oldS = G.settings; G.settings = G.settings or require("src.settings")
  local o = scene(Options, {fromTitle = true}); T.ok(o.transferButton)
  local found = false; for _, b in ipairs(o.buttons) do if b == o.transferButton then found = true end end; T.ok(found)
  T.eq(scene(Options, nil).transferButton, nil); T.eq(scene(Options, {}).transferButton, nil)
  G.settings = oldS
  local pushed; local old = Scenes.push; Scenes.push = function(n, p) pushed = {n, p} end
  local t = scene(Title)
  for _, b in ipairs(t.buttons) do if b.tkey == "common.options" then b.onClick() end end
  Scenes.push = old
  T.eq(pushed[1], "options"); T.eq(pushed[2] and pushed[2].fromTitle, true)
end)
T.it("allo scadere: errore con Esci e Riprova; Riprova dà un codice nuovo", function()
  local oldIp = LocalIP.get; LocalIP.get = function() return "192.168.1.5" end
  local made, restore = fakeSenders({"11111111", "22222222"})
  local u = scene(UI); T.eq(u.view, "choose")
  u.chooseButtons[1].onClick(); T.eq(u.view, "send"); T.eq(u.sender.code, "11111111")
  u.sender.state, u.sender.errKey = "expired", "transfer.expired"; u:update(0.1)
  T.eq(u.view, "error"); T.eq(u.errKey, "transfer.expired"); T.eq(tkeys(u.errorButtons), {"transfer.exit", "transfer.retry"})
  u.errorButtons[2].onClick(); T.eq(u.view, "send"); T.eq(u.sender.code, "22222222"); T.eq(#made, 2)
  restore(); LocalIP.get = oldIp
end)
T.it("Riprova dopo un codice sbagliato torna a scrivere il codice", function()
  local oldIp = LocalIP.get; LocalIP.get = function() return "192.168.1.5" end
  local u = scene(UI); u.chooseButtons[2].onClick(); T.eq(u.view, "receive")
  u.field:set("1234"); T.ok(not u.goButton.enabled)
  u.field:set("9999 9999"); T.eq(u.field.value, "99999999"); T.ok(u.goButton.enabled)
  u.goButton.onClick(); T.eq(u.view, "error"); T.eq(u.errKey, "transfer.badCode")
  T.ok(not u.field.focus, "con l'errore la tastiera del telefono si chiude")
  u.errorButtons[2].onClick(); T.eq(u.view, "receive"); T.eq(u.field.value, ""); T.ok(u.field.focus)
  LocalIP.get = oldIp
end)
T.it("senza rete locale: errore chiaro, niente invio", function()
  local oldIp = LocalIP.get; LocalIP.get = function() return nil end
  local made, restore = fakeSenders({"11111111"})
  local u = scene(UI); u.chooseButtons[1].onClick()
  T.eq(u.view, "error"); T.eq(u.errKey, "transfer.noNet"); T.eq(#made, 0)
  restore(); LocalIP.get = oldIp
end)
T.it("chiudere la finestra mentre aspetta annulla l'invio e non cancella niente", function()
  local oldIp = LocalIP.get; LocalIP.get = function() return "192.168.1.5" end
  local made, restore = fakeSenders({"11111111"})
  local u = scene(UI); u.chooseButtons[1].onClick()
  u:key("escape"); T.ok(made[1].cancelled); T.eq(u.view, "choose")
  u.chooseButtons[1].onClick(); u:leave(); T.ok(made[2] == nil or made[2].cancelled)
  restore(); LocalIP.get = oldIp
end)
T.it("tornando al titolo, Continua segue i salvataggi", function()
  Save.prefix = "test-"; Save.remove("run")
  local t = scene(Title); T.ok(not t.canContinue)
  local Serialize = require("src.core.serialize"); local Run = require("src.core.run")
  Save.writeText("run", Serialize.encode(Run.new{seed = 3}:serialize()))
  t:resume(); T.ok(t.canContinue)
  Save.remove("run"); t:resume(); T.ok(not t.canContinue)
  Save.prefix = ""
end)
T.it("i testi ci sono in tutte le lingue", function()
  local keys = {"transfer.button", "transfer.title", "transfer.note", "transfer.send", "transfer.receive", "transfer.sendHint",
    "transfer.valid", "transfer.sending", "transfer.cancel", "transfer.codeHint", "transfer.go", "transfer.connecting",
    "transfer.replaceQ", "transfer.replace", "transfer.sent", "transfer.received", "transfer.ok", "transfer.exit", "transfer.retry",
    "transfer.expired", "transfer.badCode", "transfer.noAnswer", "transfer.used", "transfer.version", "transfer.dropped",
    "transfer.bad", "transfer.noNet"}
  for _, l in ipairs(I18n.LANGS) do for _, k in ipairs(keys) do T.ok(I18n.strings(l)[k], l .. " " .. k) end end
  T.eq(I18n.strings("it")["transfer.sendHint"], "Sul nuovo dispositivo: Opzioni → Trasferisci dati → Ricevi, e scrivi questo codice. Stessa Wi-Fi.")
end)
end)
T.describe("scritte dei tasti nuovi", function()
T.it("le scritte stanno nei tasti in ogni lingua", function()
  local Font = require("src.gfx.font")
  local widths = {["transfer.button"] = 120, ["transfer.send"] = 118, ["transfer.receive"] = 118, ["transfer.replace"] = 110,
    ["common.no"] = 110, ["transfer.exit"] = 90, ["transfer.retry"] = 90, ["transfer.go"] = 80, ["transfer.cancel"] = 80,
    ["transfer.ok"] = 80, ["update.update"] = 68, ["update.later"] = 68, ["update.skip"] = 68}
  for _, l in ipairs(I18n.LANGS) do
    for k, w in pairs(widths) do
      local label = I18n.strings(l)[k]
      T.ok(Font.width(Font.SMALL, label) <= w - 6, l .. " " .. k .. ": '" .. label .. "' non sta in " .. w)
    end
  end
end)
end)
T.describe("opzioni su telefono", function()
T.it("su telefono le Opzioni non hanno Finestra/Schermo intero", function()
  local Platform = require("src.platform")
  local oldS = G.settings; G.settings = G.settings or require("src.settings")
  Platform.force("Android")
  local o = scene(Options, {fromTitle = true})
  T.eq(o.groups.fullscreen, nil)
  for _, k in ipairs(o.rows) do T.ok(k ~= "options.screen") end
  T.eq(o.langButton.y, o.rowY[#o.rows])
  Platform.force(nil)
  local pc = scene(Options, {fromTitle = true}); T.ok(pc.groups.fullscreen); T.eq(#pc.rows, 5)
  G.settings = oldS
end)
end)

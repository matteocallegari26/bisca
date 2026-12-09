local T = require("tests.runner"); local I18n = require("src.i18n"); local Font = require("src.gfx.font")
local Fmt = require("src.core.fmt"); local Cards = require("src.core.cards"); local Jokers = require("src.core.jokers")
local Bosses = require("src.core.bosses")

local function placeholders(s)
  local out = {}
  for k in s:gmatch("{(%w+)}") do out[#out + 1] = k end
  table.sort(out)
  return table.concat(out, ",")
end

T.describe("lingue", function()
T.it("cinque lingue, ognuna col suo nome nella propria lingua", function()
  T.eq(I18n.LANGS, {"it", "en", "fr", "es", "de"})
  T.eq(I18n.NAMES, {it = "Italiano", en = "English", fr = "Français", es = "Español", de = "Deutsch"})
  T.ok(I18n.valid("de")); T.ok(not I18n.valid("xx")); T.ok(not I18n.valid(nil))
  T.ok(not I18n.set("xx")); T.eq(I18n.current, "it")
end)
T.it("traduzione con segnaposto, chiave sconosciuta restituita com'è", function()
  I18n.set("it"); T.eq(I18n.t("shop.reroll", {price = 5}), "Rimescola (¤5)")
  I18n.set("en"); T.eq(I18n.t("shop.reroll", {price = 5}), "Reroll (¤5)")
  T.eq(I18n.t("zz.nessuna"), "zz.nessuna")
  I18n.set("it")
end)
T.it("ogni lingua ha tutte e sole le chiavi dell'italiano, con gli stessi segnaposto", function()
  local it = I18n.strings("it")
  for _, lang in ipairs(I18n.LANGS) do
    local s = I18n.strings(lang)
    for k, v in pairs(it) do
      T.ok(type(s[k]) == "string" and s[k] ~= "", lang .. ": manca " .. k)
      if s[k] then T.eq(placeholders(s[k]), placeholders(v), lang .. ": segnaposto di " .. k) end
    end
    for k in pairs(s) do T.ok(it[k] ~= nil, lang .. ": chiave in più " .. k) end
  end
end)
T.it("ogni testo di ogni lingua si scrive con i font del gioco", function()
  for _, lang in ipairs(I18n.LANGS) do
    for k, v in pairs(I18n.strings(lang)) do
      for _, ch in ipairs(Font.chars((v:gsub("{%w+}", "")))) do
        if ch ~= "\n" then
          T.ok(Font.SMALL.glyphs[ch] ~= nil, lang .. " " .. k .. ": manca '" .. ch .. "' nel font piccolo")
          T.ok(Font.BIG.glyphs[ch] ~= nil, lang .. " " .. k .. ": manca '" .. ch .. "' nel font grande")
        end
      end
    end
  end
end)
T.it("numeri nel formato di ogni lingua", function()
  I18n.set("en"); T.eq(Fmt.int(12480), "12,480"); T.eq(Fmt.num(4.5), "4.5"); T.eq(Fmt.int(2.5e16), "2.50e16")
  I18n.set("fr"); T.eq(Fmt.int(12480), "12 480"); T.eq(Fmt.num(1234.5), "1 234,5")
  I18n.set("de"); T.eq(Fmt.int(12480), "12.480"); T.eq(Fmt.num(4.5), "4,5")
  I18n.set("it"); T.eq(Fmt.int(12480), "12.480")
end)
T.it("carte, jolly e boss tradotti", function()
  I18n.set("en")
  T.eq(Cards.name(Cards.get(3, 9)), "Jack of Cups"); T.eq(Cards.strengthLabel(Cards.get(3, 9)), "strength 29/40")
  T.eq(Cards.suitName(4), "Coins"); T.eq(Jokers.name("indovino"), "The Seer"); T.eq(Bosses.name("ladro"), "The Thief")
  I18n.set("de"); T.eq(Cards.name(Cards.get(4, 10)), "König der Münzen")
  I18n.set("it")
  T.eq(Cards.name(Cards.get(1, 1)), "Asso di Bastoni"); T.eq(Jokers.name("serie"), "La Serie")
  T.eq(Jokers.desc("zero"), "Previsione 0 centrata: +4 molt"); T.eq(Bosses.desc("ladro"), "Il jolly più a sinistra è disattivato")
end)
T.it("il glifo ± del Ripensamento esiste", function()
  T.ok(Font.SMALL.glyphs["±"] ~= nil); T.ok(Font.BIG.glyphs["±"] ~= nil)
end)
T.it("Font.width misura come newImageFont (glifo + 1 px tra le lettere)", function()
  T.eq(Font.width(Font.SMALL, ""), 0)
  T.eq(Font.width(Font.SMALL, "A"), #Font.SMALL.glyphs["A"][1])
  T.eq(Font.width(Font.SMALL, "Aa"), #Font.SMALL.glyphs["A"][1] + 1 + #Font.SMALL.glyphs["a"][1])
end)
T.it("nomi di jolly e boss stanno nei loro spazi in ogni lingua", function()
  local bad = {}
  for _, lang in ipairs(I18n.LANGS) do
    I18n.set(lang)
    for _, def in ipairs(Jokers.defs) do
      local name = Jokers.name(def.id)
      -- sotto le offerte del negozio, distanti 80 px
      if Font.width(Font.SMALL, name) > 76 then bad[#bad + 1] = lang .. " " .. name .. " " .. Font.width(Font.SMALL, name) end
      if Font.width(Font.SMALL, Jokers.rarityName(def.id)) > 76 then bad[#bad + 1] = lang .. " " .. Jokers.rarityName(def.id) end
    end
    for _, b in ipairs(Bosses.defs) do
      local name = Bosses.name(b.id)
      -- riquadro del boss nel pannello di sinistra (88 px) e cartello (250 px, font grande ×1,5)
      if Font.width(Font.SMALL, name) > 84 then bad[#bad + 1] = lang .. " boss " .. name .. " " .. Font.width(Font.SMALL, name) end
      if Font.width(Font.BIG, name) * 1.5 > 236 then bad[#bad + 1] = lang .. " cartello " .. name end
    end
  end
  I18n.set("it")
  T.eq(table.concat(bad, "; "), "")
end)
end)

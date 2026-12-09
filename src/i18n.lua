-- Lingue del gioco. I testi stanno in src/lang/<codice>.lua come tabelle
-- piatte chiave → testo; "{nome}" nel testo è un segnaposto.
-- Una chiave che manca nella lingua scelta si prende dall'italiano.
local Fmt = require("src.core.fmt")

local I18n = {}

I18n.LANGS = {"it", "en", "fr", "es", "de"}
I18n.NAMES = {it = "Italiano", en = "English", fr = "Français", es = "Español", de = "Deutsch"}

-- Separatore delle migliaia e dei decimali di ogni lingua.
local NUMBERS = {
  it = {".", ","}, en = {",", "."}, fr = {" ", ","}, es = {".", ","}, de = {".", ","},
}

I18n.current = "it"

local loaded = {}

function I18n.strings(lang)
  if not loaded[lang] then loaded[lang] = require("src.lang." .. lang) end
  return loaded[lang]
end

function I18n.valid(lang)
  return lang ~= nil and I18n.NAMES[lang] ~= nil
end

function I18n.set(lang)
  if not I18n.valid(lang) then return false end
  I18n.current = lang
  Fmt.setSeparators(NUMBERS[lang][1], NUMBERS[lang][2])
  return true
end

function I18n.t(key, vars)
  local s = I18n.strings(I18n.current)[key] or I18n.strings("it")[key] or key
  if vars then
    s = s:gsub("{(%w+)}", function(k)
      local v = vars[k]
      if v == nil then return "{" .. k .. "}" end
      return tostring(v)
    end)
  end
  return s
end

return I18n

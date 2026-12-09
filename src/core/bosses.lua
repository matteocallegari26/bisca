-- Boss: una regola speciale per tutto il giro (spec sezione 10).
local I18n = require("src.i18n")

local Bosses = {}

Bosses.defs = {
  {id = "rovescio",
   rules = {reversedSuits = true}},
  {id = "notaio",
   rules = {notaio = true}},
  {id = "nebbia",
   rules = {hidePredictions = true}},
  {id = "buio",
   rules = {blindPredict = true}},
  {id = "ladro",
   rules = {disableLeftJoker = true}},
  {id = "tiranno",
   rules = {figuresZero = true}},
  {id = "strozzino",
   rules = {missCoinPenalty = 3}},
  {id = "fretta",
   rules = {timer = 8}},
}

Bosses.byId = {}
for _, b in ipairs(Bosses.defs) do Bosses.byId[b.id] = b end

-- Nome e regola nella lingua scelta (src/lang).
function Bosses.name(id) return I18n.t("boss." .. id .. ".name") end
function Bosses.desc(id) return I18n.t("boss." .. id .. ".desc") end

return Bosses

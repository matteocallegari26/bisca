-- Testo del tooltip di un jolly posseduto: nome, effetto, contatore della
-- Serie o del Collezionista, e se il Ladro lo ha disattivato.
local Jokers = require("src.core.jokers")

local JokerInfo = {}

-- Riga di stato del jolly, o nil se non ne ha una.
function JokerInfo.stateLine(inst)
  local st = type(inst.state) == "table" and inst.state or {}
  if inst.id == "serie" then return "Serie attuale: " .. (st.streak or 0) end
  if inst.id == "collezionista" then return "Totale: +" .. (st.bonus or 0) .. " fiches" end
  return nil
end

-- Testo completo; index è il posto nella colonna (1 = il più a sinistra).
function JokerInfo.text(inst, index, run)
  local def = Jokers.byId[inst.id]
  local lines = {def.name, def.desc}
  local st = JokerInfo.stateLine(inst)
  if st then lines[#lines + 1] = st end
  local rules = run and run:rules()
  if index == 1 and rules and rules.disableLeftJoker then
    lines[#lines + 1] = "Disattivato dal Ladro"
  end
  return table.concat(lines, "\n")
end

return JokerInfo

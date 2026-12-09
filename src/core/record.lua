-- Record del giocatore (spec 8.4).
local Record = {}

function Record.default()
  return {bestScore = 0, bestGiro = 0, runs = 0, sorsi = 0}
end

-- Record letto da disco, ripulito: ogni voce non valida torna al valore iniziale.
function Record.sanitize(rec)
  local out = Record.default()
  if type(rec) ~= "table" then return out end
  for k in pairs(out) do
    if type(rec[k]) == "number" and rec[k] >= 0 and rec[k] == rec[k] then out[k] = rec[k] end
  end
  return out
end

-- Restituisce un nuovo record aggiornato con la partita e se il punteggio è un nuovo record.
function Record.apply(rec, run)
  rec = rec or Record.default()
  local isNew = (run.score or 0) > (rec.bestScore or 0)
  local out = {
    bestScore = math.max(rec.bestScore or 0, run.score or 0),
    bestGiro = math.max(rec.bestGiro or 0, run.giro or 0),
    runs = (rec.runs or 0) + 1,
    sorsi = (rec.sorsi or 0) + (run.sorsi or 0),
  }
  return out, isNew
end

return Record

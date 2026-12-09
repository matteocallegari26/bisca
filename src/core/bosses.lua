-- Boss: una regola speciale per tutto il giro (spec sezione 10).
local Bosses = {}

Bosses.defs = {
  {id = "rovescio", name = "Il Rovescio",
   desc = "Ordine dei semi invertito: Bastoni il più alto, Denari il più basso",
   rules = {reversedSuits = true}},
  {id = "notaio", name = "Il Notaio",
   desc = "Sei sempre il mazziere e prevedi per ultimo: la somma delle previsioni non può essere uguale alle carte in mano",
   rules = {notaio = true}},
  {id = "nebbia", name = "La Nebbia",
   desc = "Le previsioni dei bot sono nascoste fino alla fine della mano",
   rules = {hidePredictions = true}},
  {id = "buio", name = "Il Buio",
   desc = "Fai la previsione prima di vedere le tue carte",
   rules = {blindPredict = true}},
  {id = "ladro", name = "Il Ladro",
   desc = "Il jolly più a sinistra è disattivato",
   rules = {disableLeftJoker = true}},
  {id = "tiranno", name = "Il Tiranno",
   desc = "Le figure catturate valgono 0 fiches",
   rules = {figuresZero = true}},
  {id = "strozzino", name = "Lo Strozzino",
   desc = "Ogni previsione sbagliata costa anche 3 monete",
   rules = {missCoinPenalty = 3}},
  {id = "fretta", name = "La Fretta",
   desc = "8 secondi per ogni previsione e giocata, poi si sceglie a caso",
   rules = {timer = 8}},
}

Bosses.byId = {}
for _, b in ipairs(Bosses.defs) do Bosses.byId[b.id] = b end

return Bosses

-- Porte e indirizzo del multigiocatore.
return {
  port = 47650,      -- gioco (UDP); se è occupata si prova fino a +9
  search = 47660,    -- ricerca in rete locale (UDP), fino a +9
  tries = 10,
  -- Server internet proposto a chi gioca: "indirizzo:porta". Vuoto finché non
  -- ce n'è uno acceso; nel gioco si può sempre scrivere il proprio.
  server = "",
}

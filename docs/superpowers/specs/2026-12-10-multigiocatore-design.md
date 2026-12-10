# Bisca — multigiocatore

## Cosa ha chiesto l'utente

- La partita attuale resta una voce a parte (offline); si aggiunge la voce multigiocatore.
- Si può **ospitare** una stanza o **entrare** da una lista.
- Stanze **pubbliche**: nella lista, e si entra anche con il codice.
- Stanze **private**: non sono nella lista, serve il codice.
- Pubblica/privata si cambia in qualunque momento, anche a partita in corso, e si sceglie già dal menu.
- Da 2 a 8 giocatori; si parte con almeno 2.
- Decisioni prese in chat il 10/12/2026: rete locale **e** internet, regole della **Bisca classica**, tutto nella versione 1.0.

## Approcci valutati

1. **Server di stanze che fa anche da arbitro** (scelto). Un solo programma tiene stanze, codici e partita. In rete locale gira dentro il gioco di chi ospita; per internet gira da solo su una macchina sempre accesa. Un protocollo, un codice da provare, nessuno può vedere le carte altrui guardando la rete.
2. Chi ospita fa da arbitro e il server inoltra soltanto: due modi di collegarsi da mantenere, e se chi ospita cade finisce la partita di tutti.
3. Giocatori collegati direttamente tra loro: via internet servono porte aperte sul router di casa.

## Regole (Bisca classica)

- 5 vite a testa; mani da 5, 4, 3, 2, 1 carte, poi si ricomincia; il mazziere ruota.
- Chi sbaglia la previsione perde tante vite quanta è la differenza. Nessun jolly, negozio, moneta o boss.
- Chi finisce le vite guarda; vince l'ultimo rimasto. Se gli ultimi cadono tutti nella stessa mano, si fa lo **spareggio**: tornano in gioco con una vita.
- Nella mano da una carta si vedono le carte degli altri e non la propria.
- Tempo per turno: 25 s per prevedere, 20 s per giocare; poi gioca il banco al posto tuo.
- Chi esce a metà mano: il banco finisce la mano per lui, poi è eliminato. Se resta un solo giocatore, ha vinto.

## Stanze

- Codice di 5 lettere senza I e O. Ogni stanza ha un capo: avvia, cambia pubblica/privata, può allontanare qualcuno. Se esce, il ruolo passa al successivo (su internet); in rete locale la stanza chiude, perché è il suo PC a ospitare.
- Si entra anche a partita in corso: si guarda e si gioca dalla prossima.
- Finita la partita si torna nella stanza e si può ricominciare.

## Rete

- `enet` (UDP affidabile, già dentro LÖVE). Porta 47650, o la prima libera fino a 47659.
- Rete locale: chi cerca manda un avviso broadcast sulle porte 47660–47669; chi ospita risponde con le stanze pubbliche, oppure, se l'avviso porta un codice, solo con quella stanza.
- Internet: `Bisca.exe --server [porta]` (o `love bisca.love --server`) senza finestra. L'indirizzo si scrive nel gioco e resta salvato.
- Il server locale gira in un thread suo: non si ferma se chi ospita sposta la finestra.

## Sicurezza

- I messaggi usano un formato proprio letto da un parser con limiti (dimensione, profondità, numero di elementi): mai `loadstring` su dati di rete.
- Il server controlla ogni mossa con lo stesso motore della partita singola e manda a ciascuno solo le carte che può vedere.
- Nomi ripuliti (12 caratteri, solo caratteri del font), limite di messaggi al secondo, blocco dopo troppi codici sbagliati.

## Moduli

| File | Compito |
|---|---|
| `src/net/codec.lua` | messaggi ↔ testo, con limiti |
| `src/net/match.lua` | regole della partita classica, senza rete |
| `src/net/rooms.lua` | stanze, codici, permessi, senza rete |
| `src/net/server.lua` | enet + risposta alle ricerche locali; `server_thread.lua` lo avvia in un thread |
| `src/net/client.lua` | collegamento al server e ricerca in rete locale |
| `src/net/online.lua` | stato della sessione usato dalle schermate |
| `src/net/netflow.lua` | trasforma i messaggi in eventi per il tavolo |
| `src/ui/online_menu.lua`, `room.lua`, `net_table.lua` | menu, stanza, tavolo |

## Fuori da questa versione

Chat, account, classifiche, jolly in multigiocatore, rientro automatico dopo una caduta di linea.

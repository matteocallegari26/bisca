# Bisca

**Previsioni, prese e sorsi.** Il gioco di carte da osteria diventa un roguelike in pixel art: indovini quante prese farai, sbagli e bevi, centri e fai punti. Jolly da comprare, boss che cambiano le regole, una partita senza fine e un record da battere. Da soli contro i bot, o **in 2-8 amici** in rete locale e via internet.

![Schermata del titolo](docs/img/titolo.png)

[**⬇ Scarica l'installer per Windows**](https://github.com/matteocallegari26/bisca/releases/latest/download/BiscaSetup.exe) · [Tutte le versioni](https://github.com/matteocallegari26/bisca/releases) · [Novità](CHANGELOG.md)

---

## Il gioco

Siedi al tavolo contro i bot con un mazzo di carte italiane da 40.

- **Prevedi le prese.** A ogni mano tutti ricevono lo stesso numero di carte e dichiarano quante prese faranno, da 0 al numero di carte in mano.
- **Gioca le carte.** In ogni presa vince la carta più forte, e non c'è l'obbligo di rispondere al seme. Il seme conta più del valore: Bastoni < Spade < Coppe < Denari, e dentro il seme 1 … 7, Cavallo, Fante, Re. La scala dei semi è sempre in un angolo del tavolo.
- **Sbagli? Sorsi!** Perdi una vita per ogni presa di differenza. Parti con 5 vite (massimo 9). La prima volta che arrivi a 0 torni con 1, la **vita del matto**; la seconda la partita finisce.
- **La mano da una carta.** L'ultima mano del giro si gioca con la carta "sulla fronte": non vedi la tua, ma vedi quelle di tutti gli altri.

![Il tavolo](docs/img/tavolo.png)

### Punti, jolly e boss

- **Punti = fiches × molt.** Fiches = 10 + valore delle carte catturate; molt = 1 + prese previste. Si fanno punti solo centrando la previsione.
- **22 jolly** da comprare nel negozio con le monete: aggiungono fiches, molt, moltiplicatori, vite e piccoli trucchi. Si attivano da sinistra a destra, quindi l'ordine conta: nel negozio si trascinano. Se ne tengono fino a 5.
- **Monete a fine giro:** 3 di base, +1 per ogni mano centrata, interessi (+1 ogni 5 monete, fino a +5) e +3 dopo un boss.
- **8 boss**, uno ogni 3 giri, ognuno cambia una regola: semi rovesciati, previsioni al buio, il jolly più a sinistra rubato, 8 secondi per decidere… Battuto il boss, al tavolo si siede un bot in più (fino a 7).

![Il punteggio](docs/img/punteggio.png)

![Il negozio](docs/img/negozio.png)

### Multigiocatore

Da 2 a 8 persone, con le regole della Bisca classica: 5 vite a testa, chi sbaglia la previsione ne perde una per ogni presa di differenza, il primo che arriva a 0 torna con 1 (la vita del matto), vince l'ultimo rimasto. Niente jolly né negozio.

- **Ospiti tu o entri in una stanza.** Le stanze *pubbliche* sono nella lista e si può entrare anche con il codice; in quelle *private* si entra solo con il codice di 5 lettere.
- **Pubblica o privata si cambia quando vuoi**, prima di creare la stanza, mentre si aspetta e anche a partita in corso.
- **Chi arriva a partita iniziata guarda** e gioca dalla successiva. Chi finisce le vite resta a guardare.
- **Rete locale:** stesso Wi-Fi o stesso cavo, e le stanze si trovano da sole. Non serve altro.
- **Internet:** serve un computer che faccia da server; è il gioco stesso, avviato con `server.bat`. Come si fa: [docs/server.md](docs/server.md).
- **Stessa versione per tutti**, server compreso.

Al primo avvio di una stanza Windows può chiedere il permesso per la rete: va concesso, altrimenti gli altri non ti trovano.

![La stanza](docs/img/stanza.png)

![Il tavolo in multigiocatore](docs/img/multigiocatore.png)

![La vita del matto](docs/img/vita-del-matto.png)

### Grafica

Pixel art disegnata a 1920×1080, fino a 3840×2160 sugli schermi più grandi. Le carte sono 136×208 pixel, i jolly 120×168, i ritratti 96×96. L'effetto da vecchio schermo è piatto, senza bordi curvi, e si può ridurre o spegnere dalle Opzioni.

### Cinque lingue

Italiano, English, Français, Español e Deutsch. La lingua si sceglie al primo avvio e si cambia quando vuoi dal pulsante con la bandiera in basso a destra nel titolo, oppure dalle Opzioni.

## Installazione

1. Scarica [`BiscaSetup.exe`](https://github.com/matteocallegari26/bisca/releases/latest/download/BiscaSetup.exe) dall'ultima release.
2. Avvialo e scegli se installare il gioco **solo per il tuo utente** (non servono permessi di amministratore) o **per tutti gli utenti**.
3. Trovi Bisca nel menu Start e, se lo chiedi, sul desktop. Si disinstalla da *Impostazioni → App*.

Serve Windows 10 o 11 a 64 bit.

**Senza installare:** scarica lo zip `Bisca-…-portatile.zip` dall'[ultima release](https://github.com/matteocallegari26/bisca/releases/latest), estrai la cartella dove vuoi e avvia `Bisca.exe`.

> L'installer non è firmato digitalmente: al primo avvio Windows SmartScreen può mostrare "Windows ha protetto il PC". Clicca **Ulteriori informazioni → Esegui comunque**.

### Aggiornare senza perdere nulla

- **Con l'installer:** avvia il nuovo `BiscaSetup.exe`. Riconosce la versione installata, propone **Aggiorna** e sostituisce solo i file del gioco, nella stessa cartella.
- **Con la versione portatile:** chiudi il gioco, estrai il nuovo zip sopra la cartella vecchia e sovrascrivi.

I salvataggi (partita in corso, record e opzioni) stanno in `%APPDATA%\Bisca`, fuori dalla cartella del gioco: restano dopo ogni aggiornamento e anche dopo la disinstallazione.

## Per sviluppatori

Il gioco è scritto in Lua con [LÖVE 11.5](https://love2d.org). Grafica, font, animazioni e suoni sono generati dal codice: pixel art disegnata da dati, font bitmap con lettere accentate, suoni sintetizzati. Le icone dei semi sono immagini dell'autore in `assets/semi`.

Con LÖVE installato in `C:\Program Files\LOVE`, dalla cartella del progetto:

```powershell
# giocare
& "C:\Program Files\LOVE\love.exe" .

# test
& "C:\Program Files\LOVE\lovec.exe" . --test

# giro di screenshot in shots\ (anche in un'altra lingua: --lang en|fr|es|de)
& "C:\Program Files\LOVE\lovec.exe" . --screenshot shots

# partita di prova tra più copie del gioco (anche con -Internet)
powershell -ExecutionPolicy Bypass -File tests\prova-rete.ps1 -Giocatori 4

# server per internet, senza finestra
& "C:\Program Files\LOVE\lovec.exe" . --server

# eseguibile in dist\Bisca e installer dist\BiscaSetup.exe (serve Inno Setup 6)
powershell -ExecutionPolicy Bypass -File build.ps1 -Installer
```

| Cartella | Contenuto |
|---|---|
| `src/core` | regole, bot, jolly, boss, punteggio, partita |
| `src/ui` | scene: titolo, tavolo, negozio, fine giro, opzioni, regole, lingua, multigiocatore |
| `src/net` | multigiocatore: regole in rete, stanze, server, ricerca in rete locale |
| `src/gfx` | schermo con effetto CRT, font, sprite, animazioni, particelle |
| `src/audio` | effetti sonori sintetizzati |
| `src/lang` | testi nelle cinque lingue |
| `tests` | test automatici |
| `installer` | script di Inno Setup |

---

## English

**Bisca** is a roguelike take on the Italian tavern card game: bid how many tricks you'll take, miss and drink, hit and score. Buy jokers, beat bosses that bend the rules, and chase your high score in an endless run. Or play classic Bisca with 2 to 8 friends: host a public or private room on your local network, or run the bundled server to play over the internet. Retro pixel art, CRT effect, playable in Italian, English, French, Spanish and German.

[Download the Windows installer](https://github.com/matteocallegari26/bisca/releases/latest/download/BiscaSetup.exe) (Windows 10/11, 64-bit). The installer is unsigned, so SmartScreen may warn you: choose *More info → Run anyway*.

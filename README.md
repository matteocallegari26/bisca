# Bisca

**Previsioni, prese e sorsi.** Il gioco di carte da osteria diventa un roguelike in pixel art: indovini quante prese farai, sbagli e bevi, centri e fai punti. Jolly da comprare, boss che cambiano le regole, una partita senza fine e un record da battere.

![Schermata del titolo](docs/img/titolo.png)

[**⬇ Scarica l'installer per Windows**](https://github.com/matteocallegari26/bisca/releases/latest/download/BiscaSetup.exe) · [Tutte le versioni](https://github.com/matteocallegari26/bisca/releases)

---

## Il gioco

Siedi al tavolo contro i bot con un mazzo di carte italiane da 40.

- **Prevedi le prese.** A ogni mano tutti ricevono lo stesso numero di carte e dichiarano quante prese faranno, da 0 al numero di carte in mano.
- **Gioca le carte.** In ogni presa vince la carta più forte, e non c'è l'obbligo di rispondere al seme. Il seme conta più del valore: Bastoni < Spade < Coppe < Denari, e dentro il seme 1 … 7, Cavallo, Fante, Re.
- **Sbagli? Sorsi!** Perdi una vita per ogni presa di differenza. Parti con 5 vite (massimo 9) e a 0 la partita finisce.
- **La mano da una carta.** L'ultima mano del giro si gioca con la carta "sulla fronte": non vedi la tua, ma vedi quelle di tutti gli altri.

![Il tavolo](docs/img/tavolo.png)

### Punti, jolly e boss

- **Punti = fiches × molt.** Fiches = 10 + valore delle carte catturate; molt = 1 + prese previste. Si fanno punti solo centrando la previsione.
- **22 jolly** da comprare nel negozio con le monete: aggiungono fiches, molt, moltiplicatori, vite e piccoli trucchi. Si attivano da sinistra a destra, quindi l'ordine conta: nel negozio si trascinano. Se ne tengono fino a 5.
- **Monete a fine giro:** 3 di base, +1 per ogni mano centrata, interessi (+1 ogni 5 monete, fino a +5) e +3 dopo un boss.
- **8 boss**, uno ogni 3 giri, ognuno cambia una regola: semi rovesciati, previsioni al buio, il jolly più a sinistra rubato, 8 secondi per decidere… Battuto il boss, al tavolo si siede un bot in più (fino a 7).

![Il punteggio](docs/img/punteggio.png)

![Il negozio](docs/img/negozio.png)

### Cinque lingue

Italiano, English, Français, Español e Deutsch. La lingua si sceglie al primo avvio e si cambia quando vuoi dal pulsante con la bandiera in basso a destra nel titolo, oppure dalle Opzioni.

## Installazione

1. Scarica [`BiscaSetup.exe`](https://github.com/matteocallegari26/bisca/releases/latest/download/BiscaSetup.exe) dall'ultima release.
2. Avvialo e scegli se installare il gioco **solo per il tuo utente** (non servono permessi di amministratore) o **per tutti gli utenti**.
3. Trovi Bisca nel menu Start e, se lo chiedi, sul desktop. Si disinstalla da *Impostazioni → App*.

Serve Windows 10 o 11 a 64 bit.

**Senza installare:** scarica [`Bisca-1.0.0-portatile.zip`](https://github.com/matteocallegari26/bisca/releases/latest), estrai la cartella dove vuoi e avvia `Bisca.exe`.

> L'installer non è firmato digitalmente: al primo avvio Windows SmartScreen può mostrare "Windows ha protetto il PC". Clicca **Ulteriori informazioni → Esegui comunque**.

I salvataggi (partita in corso, record e opzioni) stanno in `%APPDATA%\Bisca` e restano anche dopo la disinstallazione.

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

# eseguibile in dist\Bisca e installer dist\BiscaSetup.exe (serve Inno Setup 6)
powershell -ExecutionPolicy Bypass -File build.ps1 -Installer
```

| Cartella | Contenuto |
|---|---|
| `src/core` | regole, bot, jolly, boss, punteggio, partita |
| `src/ui` | scene: titolo, tavolo, negozio, fine giro, opzioni, regole, lingua |
| `src/gfx` | schermo con effetto CRT, font, sprite, animazioni, particelle |
| `src/audio` | effetti sonori sintetizzati |
| `src/lang` | testi nelle cinque lingue |
| `tests` | test automatici |
| `installer` | script di Inno Setup |

---

## English

**Bisca** is a roguelike take on the Italian tavern card game: bid how many tricks you'll take, miss and drink, hit and score. Buy jokers, beat bosses that bend the rules, and chase your high score in an endless run. Retro pixel art, CRT effect, playable in Italian, English, French, Spanish and German.

[Download the Windows installer](https://github.com/matteocallegari26/bisca/releases/latest/download/BiscaSetup.exe) (Windows 10/11, 64-bit). The installer is unsigned, so SmartScreen may warn you: choose *More info → Run anyway*.

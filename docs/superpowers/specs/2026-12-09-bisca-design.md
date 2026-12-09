# Bisca — documento di design

Data: 2026-12-09
Stato: bozza in attesa di approvazione (rev. 2: da gioco per browser a programma Windows con LÖVE, con installer)

## 1. Cos'è e perché

Una versione digitale per **giocatore singolo contro bot** di *Bisca*, il gioco di carte a previsione delle prese (mazzo da 40, "quante prese fai?", giro da una carta sulla fronte), trasformata in un **roguelike a partita infinita** con la struttura e la sensazione di Balatro: jolly che cambiano il punteggio, negozio tra un giro e l'altro, boss con regole speciali, punteggio *fiches × molt* che esplode a schermo, grafica pixel art retrò con effetto CRT e animazioni molto "succose".

È un **vero programma per Windows** (`Bisca.exe`), con una finestra propria e lo schermo intero, non un sito. Si installa con un **normale installer** (`BiscaSetup.exe`), che crea i collegamenti e si può disinstallare da *App installate*.

L'obiettivo del giocatore è **sopravvivere il più a lungo possibile e battere il proprio record**.

## 2. Obiettivi

- Regole di Bisca fedeli al testo originale, con le modifiche decise (5 vite, partita infinita, bot che non vengono eliminati).
- Sensazione alla Balatro: pixel art, filtro CRT su tutto lo schermo, sfondo a vortice animato, carte che fluttuano e rimbalzano, punteggio che si conta e si moltiplica, jolly che "saltano" quando si attivano, effetti sonori retrò.
- Circa 20 jolly originali, negozio, monete con interessi, boss ogni 3 giri.
- Record e partita in corso salvati su disco.
- Si distribuisce con un **installer Windows** (`BiscaSetup.exe`, in italiano) che funziona come qualsiasi installer:
  - chiede se installare **per tutti gli utenti** (in `C:\Program Files\Bisca`, servono i permessi di amministratore) o **solo per l'utente attuale** (in `%LOCALAPPDATA%\Programs\Bisca`, senza permessi);
  - permette di cambiare la cartella;
  - estrae tutti i file del gioco nella cartella scelta;
  - crea il collegamento nel **menu Start** e, con una casella spuntata di default, sul **desktop**;
  - registra il gioco in *Impostazioni → App installate*, con il suo disinstallatore;
  - alla fine offre "Avvia Bisca".
  - Si può passare agli amici: un solo file da scaricare ed eseguire.
- Interfaccia in **italiano**.

## 3. Non-obiettivi

- Multigiocatore (né sullo stesso PC né online).
- Versioni per Mac, Linux, Android o iOS (LÖVE le permetterebbe più avanti, ma non in questa versione).
- Steam, aggiornamenti automatici.
- **Firma digitale** del programma: richiede un certificato a pagamento. Senza firma, chi scarica l'installer vedrà l'avviso di Windows SmartScreen ("Windows ha protetto il PC" → *Ulteriori informazioni* → *Esegui comunque*). È normale per i giochi amatoriali.
- Account, salvataggi online, classifiche condivise.
- Musica di sottofondo (solo effetti sonori in questa versione).
- Tracciamento reale dell'alcol: i "sorsi" sono solo tema e statistica.

## 4. Anti-obiettivi (cose che lo renderebbero un fallimento anche se funziona)

- **Sembrare un programma da ufficio**: niente finestre, pulsanti o font di sistema. Tutto, testo compreso, deve essere pixel art dentro il filtro CRT.
- **Copiare Balatro**: stile e meccaniche sì, ma grafica, nomi di jolly e boss, font, suoni e palette sono originali. Nessun asset preso da Balatro o da altri giochi.
- **Ritmo lento**: le animazioni devono essere belle ma mai una noia. Servono velocità 1×/2×/4× e il clic per saltare il conteggio del punteggio.
- **Bot stupidi o bari**: i bot giocano per centrare la *propria* previsione e conoscono solo ciò che le regole permettono loro di vedere.
- **Regole poco chiare**: il giocatore deve sempre capire perché ha vinto o perso una presa (vedi tooltip con la forza della carta ed evidenziazione della carta vincente).

## 5. Vincoli tecnici

- **Motore: LÖVE 11.5** (framework 2D, linguaggio **Lua**/LuaJIT), lo stesso tipo di base usato da Balatro.
- **Nessuna libreria esterna obbligatoria.** Piccole librerie Lua a file singolo con licenza MIT sono ammesse se fanno risparmiare lavoro reale (scelta di chi costruisce), copiate nel progetto con la loro licenza.
- **Nessun asset di terzi.** Tutta la grafica (carte, semi, figure, jolly, ritratti dei bot, font) è originale. Può essere generata dal codice all'avvio oppure salvata come PNG nel progetto, a scelta di chi costruisce.
- **Risoluzione interna 480×270** (16:9):
  - il gioco si disegna su un canvas di LÖVE con filtro `nearest`;
  - il canvas viene poi disegnato a schermo attraverso lo **shader CRT** (GLSL nel linguaggio shader di LÖVE), insieme allo sfondo a vortice.
- **Finestra**:
  - ridimensionabile, con bande nere per mantenere il 16:9;
  - dimensione iniziale: il multiplo intero più grande di 480×270 che entra nello schermo (es. 1440×810 su uno schermo 1920×1080);
  - **schermo intero** con F11 o Alt+Invio, e dalle opzioni.
- **Se lo shader non è supportato** (scheda video molto vecchia) si disegna il canvas ingrandito senza CRT e con sfondo semplice. Il gioco deve restare giocabile.
- Obiettivo **60 fps** su un portatile medio con Windows 10/11.
- **Logica di gioco separata dalla grafica**: regole, punteggio, jolly, boss e bot sono moduli Lua che non chiamano `love.graphics` né `love.audio`, così si possono testare da soli.
- **Casualità con seme**: generatore deterministico di LÖVE (`love.math.newRandomGenerator`), quindi stessa partita con lo stesso seme. Il seme viene mostrato a fine partita.
- **Salvataggi** con `love.filesystem`, nella cartella dati utente di Windows (`%APPDATA%\Bisca`).

## 6. Approcci considerati

### 6.1 Prima scelta (superata): gioco per browser

All'inizio era stato scelto un gioco HTML/JavaScript su canvas con CRT in WebGL. **L'utente ha poi chiesto un vero programma per Windows**, non "tipo sito", quindi questa strada è abbandonata.

### 6.2 Scelta attuale: programma per Windows

| | Approccio | Pro | Contro |
|---|---|---|---|
| **1** | **LÖVE + Lua** | **Nato per giochi 2D, è la stessa base di Balatro; shader nativi per il CRT; `.exe` leggero; avvio istantaneo** | **Serve installare LÖVE (~10 MB) per lo sviluppo; codice in Lua** |
| 2 | Godot | Editor visuale, motore completo | Pesante; per l'eseguibile servono pacchetti grossi; gran parte del lavoro passa dall'editor; eccessivo per un gioco di carte 2D |
| 3 | Versione web in una finestra (Electron/Tauri) | Produce un `.exe` | Sotto resta un sito: è esattamente ciò che l'utente non vuole |

**Scelto: LÖVE** (deciso dall'utente).

### 6.3 Installer

| | Strumento | Pro | Contro |
|---|---|---|---|
| **1** | **Inno Setup** | **Gratuito, molto diffuso; la scelta "tutti gli utenti / solo per me" è già integrata; italiano incluso; script semplice** | **Va installato per lo sviluppo (~5 MB)** |
| 2 | NSIS | Gratuito, molto flessibile | La scelta per utente richiede plugin e molto più script |
| 3 | MSI (WiX) | Formato "aziendale" di Microsoft | Complesso, pensato per le aziende; nessun vantaggio qui |

**Scelto: Inno Setup** (scelta mia: l'utente ha chiesto un installer "come qualsiasi installer" senza indicare lo strumento).

## 7. Regole del gioco

### 7.1 Mazzo e forza delle carte

- 40 carte: 4 semi × 10 valori.
- **Ordine dei semi** (dal più basso): Bastoni < Spade < Coppe < Denari.
- **Ordine dei valori** (dal più basso): A, 2, 3, 4, 5, 6, 7, **Cavallo, Fante**, Re. Si segue l'ordine del testo originale, con il Cavallo sotto il Fante.
- **Il seme conta più del valore**: `forza = indiceSeme × 10 + indiceValore` (da 0 a 39). Ogni carta ha una forza unica. Il 2 di Spade batte il 7 di Bastoni; il Re di Denari batte tutto.
- **Non c'è l'obbligo di rispondere al seme**: in ogni presa vince la carta più forte.
- **Valore in fiches** di una carta (serve al punteggio): A=1 … 7=7, Cavallo=8, Fante=9, Re=10.

### 7.2 Tavolo e turni

- Al tavolo ci sono il giocatore (in basso al centro) e i bot disposti ad arco intorno.
- Si gioca in **senso antiorario** visto dall'alto: dopo il giocatore tocca al bot alla sua destra, poi a quelli in alto da destra a sinistra, poi a quelli a sinistra.
- **Il mazziere ruota** di un posto in senso antiorario a ogni mano. Il primo a fare la previsione e a giocare la prima carta è il giocatore dopo il mazziere.
- Chi vince una presa apre la successiva.

### 7.3 Mani e giri

- Un **giro** è composto da 5 mani: con 5, 4, 3, 2 e 1 carta a testa.
- Il mazzo viene rimescolato a ogni mano.
- Finito il giro se ne inizia un altro, all'infinito, finché il giocatore ha vite.

### 7.4 Previsione

- A turno ogni giocatore dichiara quante prese farà, da 0 al numero di carte che ha in mano.
- **Nessun vincolo sulla somma** delle previsioni (come nel testo originale). Il vincolo esiste solo con il boss *Il Notaio*.
- Le previsioni di tutti sono visibili, salvo con il boss *La Nebbia*.

### 7.5 Mano da una carta ("sulla fronte")

- Il giocatore **non vede la propria carta**: compare coperta, con un "?" sopra il suo spazio. Vede invece le carte dei bot, mostrate sopra le loro teste.
- Ogni bot vede la carta del giocatore e quelle degli altri bot, ma non la propria.
- Dopo le previsioni le carte vengono scoperte una alla volta, in ordine di gioco. Con una sola carta non c'è nulla da scegliere.

### 7.6 Vite e sorsi

- Il giocatore parte con **5 vite**, fino a un massimo di **9**.
- Se a fine mano prese e previsione non coincidono, perde **|previsione − prese|** vite. A schermo compare "+N SORSI" e il totale dei sorsi della partita aumenta.
- **A 0 vite la partita finisce.**
- **I bot non hanno vite che contano**: sono il tavolo e non vengono mai eliminati. Se sbagliano compare comunque un "+N sorsi" per divertimento, senza effetti sul gioco.

### 7.7 Numero di bot e difficoltà

- Si parte con **3 bot** (4 giocatori in tutto).
- **Ogni boss superato si aggiunge un bot**, fino a 7 (8 giocatori × 5 carte = 40, l'intero mazzo).
- **Livello dei bot**, che sale con i giri:
  - giri 1–2, *principiante*: sbaglia di proposito circa il 30% delle scelte e non conta le carte uscite;
  - giri 3–5, *esperto*: sbaglia circa il 15% e conta le carte uscite;
  - dal giro 6, *maestro*: sbaglia circa il 5%, conta le carte e tiene conto delle previsioni altrui per capire quali prese sono "contese".

## 8. Punteggio e monete

### 8.1 Punti (fiches × molt)

Si calcolano solo quando il giocatore **centra la previsione**:

1. **Fiches** = 10 di base + il valore in fiches di **tutte le carte catturate** nelle prese vinte (tutte le carte della presa, comprese le proprie).
2. **Molt** = 1 + le prese previste.
3. Si applicano i jolly in due fasi:
   - **fase carte**: mentre ogni carta catturata viene contata, si attivano i jolly "per carta" (es. Il Tesoriere, Lo Spadaccino). Sono tutti effetti "+", quindi il loro ordine non cambia il risultato;
   - **fase jolly**: tutti gli altri jolly si attivano **rigorosamente da sinistra a destra**, ciascuno con il suo "+" o "×" applicato subito. Per questo l'ordine dei jolly conta, e trascinarli nel negozio è una scelta strategica (es. "+4 molt" prima di "×2" vale più che dopo).
   - Lo Specchio agisce nella fase del jolly che copia.
4. **Punti della mano** = fiches × molt, arrotondato per difetto, e si sommano al punteggio della partita.

Se la previsione è sbagliata la mano vale 0 punti.

**Sequenza animata** (il momento clou):
- le carte catturate saltellano una alla volta mentre compare "+valore" e il contatore delle fiches sale, con un suono di tono crescente;
- i jolly si attivano uno per volta, sobbalzando, con scritte come "+4 MOLT" o "×2";
- il riquadro fiches × molt "sbatte" e il totale vola nel punteggio della partita;
- sui punteggi alti lo schermo trema e partono le particelle.

### 8.2 Monete

Valori iniziali, da tenere in un'unica tabella di configurazione per poterli bilanciare:

- **Monete iniziali**: 4.
- **A fine giro**:
  - +3 di base;
  - +1 per ogni mano centrata nel giro;
  - **interessi**: +1 ogni 5 monete possedute, al massimo +5;
  - +3 se il giro era un boss.
- La schermata di fine giro mostra queste voci contate una alla volta.

### 8.3 Negozio

Si apre dopo il riepilogo di fine giro. Contiene:

- **3 jolly casuali** tra quelli che il giocatore non possiede ancora, estratti con queste probabilità:
  - comune 65%, prezzo 4;
  - non comune 28%, prezzo 6;
  - raro 7%, prezzo 8.
- **+1 vita**: costa 5 monete, e il prezzo sale di 3 a ogni acquisto nella stessa partita. Non disponibile se si hanno già 9 vite.
- **Rimescola**: costa 2 monete, +1 a ogni rimescolata nello stesso negozio.
- **I tuoi jolly**: massimo 5 posti. Si possono **riordinare trascinandoli** (l'ordine conta) e **rivendere** a metà prezzo arrotondata per difetto, minimo 1.
- Se il prossimo giro è un boss, viene annunciato nel negozio.
- Pulsante **"Prossimo giro"**.

### 8.4 Record

Salvati su disco:
- punteggio migliore;
- giro più lontano raggiunto;
- partite giocate;
- sorsi totali.

Il record si aggiorna a fine partita, con la scritta "NUOVO RECORD!" se viene battuto.

## 9. Jolly (lista iniziale)

Nomi ed effetti sono originali. Ogni jolly ha un ritratto pixel distinto, una cornice colorata in base alla rarità e un tooltip con l'effetto.

| # | Nome | Rarità | Effetto |
|---|---|---|---|
| 1 | Il Tesoriere | Comune | Ogni Denari catturato: +5 fiches |
| 2 | Il Coppiere | Comune | Ogni Coppe catturata: +5 fiches |
| 3 | Lo Spadaccino | Comune | Ogni Spade catturata: +1 molt |
| 4 | Il Boscaiolo | Comune | Ogni Bastoni catturato: +1 molt |
| 5 | L'Avido | Comune | +1 moneta per ogni presa fatta, anche se sbagli la previsione |
| 6 | Lo Zero | Comune | Previsione 0 centrata: +4 molt |
| 7 | Il Gemello | Comune | Nella mano da 2 carte: ×2 molt |
| 8 | Il Ritardatario | Comune | Ogni presa vinta giocando per ultimo: +15 fiches |
| 9 | L'Indovino | Comune | Durante la previsione mostra quante prese stimerebbe un bot esperto con la tua mano |
| 10 | L'Oste | Non comune | Prevedi 0 e fai 0: +1 vita |
| 11 | Il Baro | Non comune | Una volta per mano, clicca un bot per scoprire una sua carta a caso |
| 12 | Il Sommelier | Non comune | Nella mano da 1 carta: ×3 molt |
| 13 | Il Banchiere | Non comune | +1 molt ogni 5 monete possedute |
| 14 | La Serie | Non comune | +1 molt per ogni mano centrata di fila; torna a 0 quando sbagli (mostra il contatore) |
| 15 | Il Collezionista | Non comune | Guadagna +4 fiches permanenti ogni volta che centri una previsione (mostra il totale) |
| 16 | Il Ribaltone | Non comune | Ogni presa vinta con un Bastoni: ×1,5 molt |
| 17 | Il Ritrattista | Non comune | Ogni figura (Cavallo, Fante, Re) catturata: +10 fiches |
| 18 | Il Cappotto | Raro | Prevedi e fai tutte le prese della mano: ×3 molt |
| 19 | Il Salvagente | Raro | La prima previsione sbagliata di ogni giro non toglie vite |
| 20 | Lo Specchio | Raro | Copia l'effetto del jolly alla sua destra |
| 21 | Lo Specchietto | Raro | Nella mano da 1 carta vedi la tua carta |
| 22 | Il Ripensamento | Raro | Una volta per giro, dopo la prima presa, puoi cambiare la tua previsione di ±1 |

## 10. Boss

- I giri **3, 6, 9, …** sono giri boss.
- Prima di iniziare compare un grande cartello con nome e regola del boss; lo sfondo cambia colore (rosso/viola) per tutto il giro.
- Il boss viene estratto a caso senza ripetizioni finché non sono usciti tutti, poi si ricomincia.
- **Superare il giro** (finirlo con almeno una vita) dà +3 monete e fa sedere un nuovo bot.

| Nome | Regola per tutto il giro |
|---|---|
| Il Rovescio | Ordine dei semi invertito: Bastoni il più alto, Denari il più basso |
| Il Notaio | Sei il mazziere in ogni mano del giro, quindi prevedi per ultimo; la somma di tutte le previsioni non può essere uguale al numero di carte della mano (il numero vietato si vede in grigio) |
| La Nebbia | Le previsioni dei bot sono nascoste fino alla fine della mano |
| Il Buio | Fai la previsione prima di vedere le tue carte |
| Il Ladro | Il jolly più a sinistra è disattivato |
| Il Tiranno | Le figure catturate valgono 0 fiches |
| Lo Strozzino | Ogni previsione sbagliata costa anche 3 monete (senza scendere sotto 0) |
| La Fretta | 8 secondi per ogni previsione e giocata; allo scadere si sceglie a caso |

## 11. Bot

- **Previsione**: per ogni carta in mano si stima la probabilità che vinca una presa, in base a quante carte più forti potrebbero avere gli avversari (contando le carte già viste, a seconda del livello). Le probabilità si sommano e il totale si arrotonda.
- **Mano da una carta**: il bot non conosce la propria carta, ma vede tutte le altre. Calcola la probabilità che la sua carta, una tra quelle non visibili, batta la più forte che vede, e prevede 1 se è sopra il 50%.
- **Gioco delle carte**:
  - se ha ancora bisogno di prese, gioca la carta più bassa che batte quella attualmente vincente; se apre la presa, sceglie la carta con buone probabilità di vincere senza sprecare la più forte;
  - se ha già raggiunto la previsione, gioca la carta più alta che perde comunque, oppure la più bassa che ha;
  - se gli servono tutte le prese rimanenti, gioca la più forte.
- **Personaggi**: ogni bot ha un nome italiano simpatico (es. "Nonna Pina", "Zio Gino", "Il Geometra") e un ritratto pixel. Accanto al ritratto si vedono la previsione, le prese fatte e le carte coperte rimaste.
- Il ritmo delle mosse dei bot ha piccole pause variabili, perché sembrino "pensare".

## 12. Schermate e flusso

1. **Titolo**: logo "BISCA" in pixel art sopra il vortice animato. Pulsanti: *Gioca*, *Continua* (se c'è una partita salvata), *Regole*, *Opzioni*, *Record*, *Esci*.
2. **Introduzione del giro**: "GIRO N" e, se previsto, il cartello del boss.
3. **Tavolo**: il cuore del gioco.
   - *Distribuzione*: le carte volano dal mazzo a ciascun giocatore, una alla volta, con un suono.
   - *Previsione*: quando tocca al giocatore compare una fila di pulsanti numerati da 0 a N (anche tasti 0–5); le previsioni dei bot appaiono come gettoni accanto ai loro ritratti.
   - *Gioco*: passando sopra una carta questa si alza e si inclina verso il cursore; il clic la seleziona e il secondo clic (o il pulsante *Gioca*) la gioca. La carta vola al centro. Quando la presa è completa la carta vincente lampeggia e trema, poi le carte scivolano verso il vincitore e il suo contatore di prese aumenta.
   - *Fine mano*: riepilogo previsione/prese per ogni giocatore con ✓/✗, poi la sequenza del punteggio oppure la perdita di vite (il cuore si spezza e compare "+N SORSI").
4. **Fine giro**: le monete contate voce per voce.
5. **Negozio**.
6. **Fine partita**: punteggio, giro raggiunto, sorsi totali, seme, eventuale "NUOVO RECORD!". Pulsanti *Ancora* e *Menu*.
7. **Pausa** (tasto Esc o pulsante): *Riprendi*, *Opzioni*, *Regole*, *Abbandona*.

- **Regole**: alcune pagine illustrate, compresa una tabella con la forza di semi e valori.
- **Opzioni**:
  - velocità delle animazioni 1×/2×/4×;
  - volume degli effetti;
  - intensità del CRT (spento/leggero/pieno);
  - finestra o schermo intero.
- **Salvataggio della partita**: lo stato viene salvato all'ingresso di ogni negozio, così chiudendo il gioco si riprende con *Continua*.

### 12.1 Schema del tavolo (480×270)

```
┌──────────────────────────────────────────────────────────────────┐
│┌──────────┐      [Zio Gino]  [Il Geometra]  [Nonna Pina]   ┌────┐│
││ GIRO 2   │       prev 1      prev 0          prev 2       │ J1 ││
││ MANO 3/5 │       prese 0     prese 0         prese 1      ├────┤│
││ ♥♥♥♥♡    │                                                │ J2 ││
││──────────│             ┌──┐  ┌──┐  ┌──┐                   ├────┤│
││ PUNTI    │             │  │  │  │  │  │  ← presa in corso  │ J3 ││
││  12.480  │             └──┘  └──┘  └──┘                   ├────┤│
││ ┌──┐ ┌──┐│                                                │ J4 ││
││ │FI│×│MO││     ┌──┐┌──┐┌──┐┌──┐                          ├────┤│
││ └──┘ └──┘│     │  ││  ││  ││  │     PREV 2  PRESE 1       │ J5 ││
││ ¤ 7      │     └──┘└──┘└──┘└──┘     [ GIOCA ]            └────┘│
│└──────────┘          la tua mano                               │
└──────────────────────────────────────────────────────────────────┘
```

- **Pannello sinistro**: giro, mano, vite, punteggio, riquadro fiches × molt e monete.
- **Arco in alto**: bot.
- **Centro**: la presa in corso.
- **In basso**: la mano del giocatore.
- **Colonna destra**: i jolly.

Le posizioni esatte sono a scelta di chi costruisce, nel rispetto di questo schema.

## 13. Grafica, effetti e suono

- **Carte** (circa 34×52 pixel interni):
  - numeri con i simboli del seme disposti come nelle carte italiane;
  - figure con un piccolo ritratto pixel (Fante, Cavallo con testa di cavallo, Re con corona);
  - ogni seme ha forma **e** colore propri (Denari oro, Coppe rosso, Spade azzurro, Bastoni verde/marrone), così si distinguono anche senza colori;
  - dorso con un motivo originale.
- **Tooltip** su ogni carta: nome della carta e forza (es. "Fante di Coppe — forza 29/40").
- **Font**: bitmap pixel originale, in due misure (piccolo circa 4×6, grande circa 5×7, più scala ×2 per i titoli). Si carica con `love.graphics.newImageFont`. Deve supportare lettere accentate (à è é ì ò ù), cifre, `+ × ¤ ? ! . , : / % ♥`.
- **Filtro CRT** (shader):
  - lieve curvatura dello schermo;
  - linee di scansione;
  - leggera aberrazione cromatica;
  - vignettatura;
  - bagliore leggero;
  - sottile sfarfallio e rumore.
  - Intensità regolabile dalle opzioni.
- **Sfondo**: vortice di colore animato calcolato in uno shader, dietro il livello di gioco (che ha lo sfondo trasparente). Il colore cambia con lo stato: verde/acqua normale, rosso/viola per il boss, blu nel negozio.
- **Puntatore**: la posizione del mouse va convertita con la stessa funzione di curvatura usata dallo shader (oltre a togliere le bande nere e la scala), così i clic colpiscono esattamente ciò che si vede.
- **Animazioni**:
  - un sistema di interpolazioni con curve di accelerazione (rimbalzo, elastico, ecc.), moltiplicato per la velocità scelta;
  - le carte in mano ondeggiano leggermente;
  - inclinazione verso il cursore al passaggio;
  - tremolio dello schermo;
  - particelle (monete, scintille);
  - scritte che salgono e svaniscono.
- **Suoni** sintetizzati dal codice (onde generate in `love.sound.newSoundData`), senza file audio:
  - distribuzione, giocata, passaggio sulle carte, presa vinta;
  - conteggio delle fiches a tono crescente, molt, attivazione dei jolly;
  - vita persa, moneta, acquisto, ingresso del boss.
- **Input**: mouse (passaggio, clic, trascinamento dei jolly) e tastiera (Esc pausa, F11 schermo intero, tasti 0–5 per la previsione).

## 14. Struttura del progetto (indicativa)

```
conf.lua               titolo finestra, dimensioni, identità dei salvataggi
main.lua               avvio, ciclo di gioco, gestione delle scene
src/core/              logica pura, testabile: rng, carte e regole, punteggio,
                       jolly, boss, bot, stato della partita, configurazione
src/gfx/               font, sprite, renderer, shader CRT e sfondo,
                       interpolazioni, particelle
src/ui/                scene (titolo, tavolo, negozio, fine giro, fine partita,
                       regole, opzioni) e widget (pulsante, tooltip)
src/audio/             effetti sonori sintetizzati
tests/                 test della logica
assets/bisca.ico       icona del gioco (finestra, collegamenti, installer)
installer/bisca.iss    script dell'installer (Inno Setup)
build.ps1              crea dist\Bisca\Bisca.exe e dist\BiscaSetup.exe
```

La logica produce una sequenza di **eventi** (carta distribuita, carta giocata, presa vinta, passo del punteggio, vita persa, …). Le scene li animano uno dopo l'altro, e la logica attende l'input del giocatore quando serve. Il motore delle regole non deve dipendere dalla grafica.

### 14.1 Creazione dell'eseguibile e dell'installer

`build.ps1` fa tutto con un comando:
1. lancia i test e si ferma se falliscono;
2. comprime il gioco in `bisca.love`;
3. lo unisce a `love.exe` per ottenere `Bisca.exe`;
4. copia accanto le DLL di LÖVE e la sua licenza in `dist\Bisca\`;
5. compila l'installer con **Inno Setup 6** (`ISCC.exe installer\bisca.iss`), producendo `dist\BiscaSetup.exe`.

L'installer è fatto con **Inno Setup**: è gratuito, è lo standard per i programmi Windows indipendenti e gestisce da solo quasi tutto ciò che serve:
- la finestra "Installa per tutti gli utenti / solo per me" (`PrivilegesRequiredOverridesAllowed=dialog`);
- la cartella predefinita giusta in entrambi i casi (`{autopf}\Bisca`);
- l'interfaccia in italiano;
- i collegamenti, il disinstallatore e la voce in *App installate*.

Dettagli dell'installer:
- **Icona** `bisca.ico` (pixel art del gioco, a più risoluzioni) usata per l'installer, per i collegamenti e per la finestra del gioco.
- **Disinstallazione**: rimuove i file del gioco e i collegamenti, ma **lascia i salvataggi** (record e partita) in `%APPDATA%\Bisca`, così reinstallando non si perde il record.
- **Aggiornamento**: rieseguire un installer più nuovo sovrascrive l'installazione esistente, mantenendo la stessa cartella.
- Facoltativo, a scelta di chi costruisce: incorporare l'icona anche nel file `Bisca.exe`, così da vederla in Esplora file. Senza, l'eseguibile mostra l'icona di LÖVE, mentre collegamenti e installer mostrano comunque quella di Bisca.

## 15. Verifica

- **Test della logica** con un piccolo sistema di test senza librerie, avviati con `lovec . --test` (la versione di LÖVE con console): stampano i risultati ed escono con un codice d'errore se qualcosa fallisce. Coprono:
  - ordine delle forze e vincitore della presa;
  - sequenza di mani e giri, rotazione del mazziere;
  - formula del punteggio;
  - ogni jolly e ogni boss;
  - monete e interessi, vite e fine partita;
  - previsioni dei bot plausibili (es. una mano con il Re di Denari prevede almeno 1 presa);
  - nessuna mossa illegale dei bot;
  - salvataggio e ripresa della partita.
- **Controllo visivo**: una modalità di debug (es. `love . --screenshot`) gioca da sola con un seme fisso, salva uno screenshot di ogni schermata (titolo, tavolo, punteggio, mano da una carta, negozio, boss, fine partita) e si chiude. Gli screenshot vengono controllati uno per uno.
- **Prova finale del gioco**: si avvia l'`.exe` prodotto da `build.ps1` e si gioca almeno un giro completo fino al negozio.
- **Prova dell'installer**, in modalità "solo per me" (non servono permessi di amministratore):
  - l'installazione finisce senza errori;
  - i file sono nella cartella scelta;
  - i collegamenti nel menu Start e sul desktop avviano il gioco con l'icona giusta;
  - il gioco compare in *App installate*;
  - la disinstallazione rimuove file e collegamenti e lascia i salvataggi.
  - La modalità "per tutti gli utenti" la prova l'utente, perché richiede la conferma dell'amministratore.

## 16. Decisioni prese dall'utente

- Si gioca da soli contro i bot.
- Grafica e animazioni in stile Balatro (con grafica originale).
- Jolly personalizzati e punti.
- Si parte con 5 vite.
- Partita infinita: più si va avanti, più si batte il record.
- Punti (fiches × molt) separati dalle monete per il negozio, come in Balatro.
- Proposte su punteggio, monete, negozio, boss e bot accettate ("va bene così").
- **Vero programma per Windows, non un sito**, fatto con **LÖVE**.
- **Installer come qualsiasi programma**: scelta tra tutti gli utenti e solo l'utente attuale, file estratti nella cartella, collegamenti.

## 17. Scelte fatte da me (correggibili)

- Ordine Cavallo < Fante, come nel testo originale.
- I bot non hanno vite: un bot in più a ogni boss superato, fino a 7.
- Massimo 9 vite; massimo 5 jolly.
- Tutti i valori numerici delle sezioni 8, 9 e 10 sono iniziali e vanno in una tabella di configurazione.
- Risoluzione interna 480×270; finestra iniziale al multiplo intero più grande che entra nello schermo; F11/Alt+Invio per lo schermo intero.
- Nessuna musica in questa versione.
- Salvataggio della partita all'ingresso del negozio. A fine partita il salvataggio viene cancellato.
- I jolly di fine mano si attivano rigorosamente da sinistra a destra, quindi l'ordine conta (sezione 8.1).
- Con Il Notaio il giocatore è mazziere per tutto il giro, così cambia l'ordine delle previsioni ma la regola sulla rotazione resta semplice.
- Il Ribaltone si attiva nella fase jolly (×1,5 per ogni presa vinta con un Bastoni), non nella fase carte.
- LÖVE 11.5 e Inno Setup 6 vanno installati sul PC per lo sviluppo (con il permesso dell'utente); chi riceve il gioco deve solo eseguire `BiscaSetup.exe`.
- Installer fatto con Inno Setup, in italiano.
- Collegamento sul desktop spuntato di default; quello nel menu Start c'è sempre.
- La disinstallazione lascia i salvataggi.
- Nessuna firma digitale (avviso SmartScreen accettato).

## 18. Lasciato a chi costruisce

- La palette esatta, il disegno dei singoli sprite, dei ritratti e del logo.
- Se generare la grafica dal codice o salvarla come PNG.
- I nomi dei bot.
- Le durate esatte delle animazioni.
- Le posizioni precise degli elementi dentro lo schema del tavolo.
- I dettagli interni degli shader (purché ci siano gli effetti elencati).
- Come organizzare internamente gli eventi e le scene.
- L'uso di eventuali piccole librerie MIT a file singolo.
- Se incorporare l'icona anche dentro `Bisca.exe` (l'icona di collegamenti e installer invece è obbligatoria).
- Il testo delle pagine dell'installer (licenza/benvenuto), purché in italiano.
- Il numero di versione: si parte da 1.0.0.
- Il nome dell'editore mostrato in *App installate*: di default "Bisca"; l'utente può indicarne un altro.

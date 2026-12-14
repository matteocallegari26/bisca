# Bisca 1.4 — telefoni, avviso di aggiornamento, trasferimento dei dati

Data: 2026-12-14
Stato: in attesa di approvazione

## 1. Cos'è e perché

La 1.4 porta Bisca su **Android** e **iPhone**, aggiunge un **tasto GitHub** e un **avviso quando esce una versione nuova**, e permette di **spostare i salvataggi da un dispositivo all'altro con un codice**. La release la costruisce **GitHub Actions**: un solo script produce tutti i file e prepara la release.

Lo scopo, come lo leggiamo dalla conversazione: far arrivare il gioco a più persone (dopo il lavoro sulla visibilità del repository) e far seguire i salvataggi a chi cambia dispositivo.

## 2. Obiettivi

- **File della release 1.4:** `BiscaSetup.exe`, `Bisca-1.4-portatile.zip`, `Bisca-1.4.apk`, `Bisca-1.4.ipa`, più `bisca.love` (serve per il server su Linux, come prima).
- **Icone e nome del gioco dappertutto**, mai quelli di LÖVE: icona dell'app Android, icone dell'app iPhone (tutte le misure), nome "Bisca".
- **Tasto GitHub** nel titolo: apre la pagina del repository nel browser, su Windows, Android e iPhone.
- **Avviso di aggiornamento** all'avvio con tre tasti: *Aggiorna*, *Dopo*, *Salta*.
- **Online serve l'ultima versione**, come oggi, anche su telefono.
- **Trasferimento dei dati** tra due dispositivi qualsiasi (PC, Android, iPhone, in ogni direzione) con un codice; il nuovo controlla e conferma, solo allora il vecchio cancella.
- **Release con GitHub Actions**: test, costruzione di tutti i file, release **in bozza** con le note del CHANGELOG; la pubblicazione avviene solo dopo le prove.
- Ogni release dice cosa è stato aggiunto, modificato e tolto; README in inglese.

## 3. Non obiettivi

- **Nintendo Switch (.nsp) e PlayStation (.pkg)**: esclusi. I pacchetti ufficiali richiedono di essere sviluppatori approvati da Nintendo o Sony; quelli non ufficiali si installano solo su console modificate aggirando le protezioni. Di conseguenza niente QR code per le console.
- **Firma Apple** e App Store, **Play Store**: l'.ipa non è firmata (si installa con AltStore o Sideloadly), l'.apk si scarica da GitHub.
- **Trasferimento via internet**: nella 1.4 il trasferimento funziona tra dispositivi sulla **stessa rete** (stessa Wi-Fi o cavo). Via internet servirebbe un server sempre acceso, che oggi non c'è.
- Nessun cambiamento alle regole del gioco.

## 4. Da evitare (sarebbe un fallimento anche se "funziona")

- Perdere dati nel trasferimento: il vecchio dispositivo non cancella **mai** prima della conferma del nuovo.
- Un avviso di aggiornamento che disturba: al massimo una volta per avvio, e *Salta* deve davvero tacere per quella versione.
- Pubblicare come "Latest" una release non provata: la release nasce in bozza.
- Rendere il gioco su PC peggiore: su Windows tutto resta come nella 1.3, più le novità.
- Testi tagliati in una delle cinque lingue.

## 5. Vincoli

- LÖVE **11.5**, Lua, nessuna libreria esterna obbligatoria (come da design iniziale).
- LÖVE 11 non ha https. Su Windows il controllo della versione usa WinHTTP (`src/net/latest_thread.lua`), che su telefono non esiste.
- Su iPhone (iOS 14 e successivi) la ricerca delle stanze in rete locale con avvisi broadcast non è permessa alle app senza un'autorizzazione speciale di Apple; le connessioni dirette a un indirizzo sì, dopo il permesso "Rete locale".
- Nessun Mac a disposizione: l'.ipa si costruisce solo sui Mac di GitHub Actions. Non c'è un iPhone per provarla.
- Il repository è pubblico: le build su GitHub Actions sono gratuite.
- I salvataggi su telefono stanno nella memoria dell'app: disinstallarla li cancella.
- Installazioni e prove dell'installer sul PC dell'utente: solo nel suo terminale e col suo permesso esplicito in chat.

## 6. Approcci considerati

**Release.**
1. *Tutto su GitHub Actions* (scelto dall'utente): un solo script, file sempre dalla stessa fonte; la chiave Android va nei segreti del repository.
2. Solo l'iPhone su GitHub, il resto in locale: chiave solo sul PC, ma release costruita in due posti.

**https su telefono** (per l'ultima versione).
1. *Chiamare il sistema del telefono da Lua* con l'FFI di LuaJIT (scelto): su Android le classi Java `java.net` tramite JNI, su iPhone `NSURLConnection` tramite il runtime Objective-C. Si legge l'indirizzo finale dopo il rimando di GitHub (`.../releases/tag/v1.4`), come oggi. Non serve ricompilare LÖVE.
2. Compilare la libreria `lua-https` di LÖVE 12 dentro le versioni per telefono: più solida, ma obbliga a ricostruire LÖVE da sorgente per Android e iPhone.
3. Passare a LÖVE 12: troppo rischio per una versione sola.

**Android.**
1. *Riconfezionare l'APK ufficiale di LÖVE 11.5 per i giochi* (scelto): si aggiungono il gioco, il nome, le icone e la firma. È il metodo indicato da LÖVE per distribuire i giochi, e non richiede di compilare codice nativo.
2. Compilare `love-android` da sorgente con Gradle: più controllo, molto più lento e fragile.

**iPhone.** Progetto Xcode ufficiale di LÖVE 11.5 per iOS, con il gioco dentro l'app, costruito senza firma sul Mac di GitHub e impacchettato come `.ipa`.

**Trasferimento.**
1. *Codice di 8 cifre che contiene parte dell'indirizzo del vecchio dispositivo* (scelto; l'utente ha chiesto 5 caratteri o 8 cifre): il nuovo si collega direttamente, senza cercare in rete. Funziona anche su iPhone, dove la ricerca broadcast è bloccata.
2. Codice di 5 caratteri e ricerca in rete come le stanze: un po' più corto, ma su iPhone non trova niente.
3. Passare da un server internet: oggi non ce n'è uno pubblico.

## 7. Cosa vede e fa chi gioca

### 7.1 Tasto GitHub
- Nel titolo, in basso a sinistra, accanto a "v1.4": un piccolo tasto con un'**icona originale in pixel art** (un ramo di codice: tre nodi uniti da linee) e la scritta **GitHub**, nello stile del gioco. Il gatto di GitHub non si ridisegna: è il personaggio e marchio di GitHub. L'icona si disegna da codice come il resto della grafica, senza scaricare niente. (Rev. 2026-12-14, nel piano di lavoro.)
- Si illumina come gli altri tasti; un clic o un tocco apre `https://github.com/matteocallegari26/bisca` nel browser.

### 7.2 Avviso di aggiornamento
- All'avvio il gioco chiede a GitHub qual è l'ultima versione (in sottofondo, come oggi dal multigiocatore; nessun dato di chi gioca).
- Se è più nuova della propria e non è stata saltata, sul titolo compare un pannello:

```
        È uscita una nuova versione!
           Bisca 1.5  (tu hai la 1.4)

   [ Aggiorna ]     [ Dopo ]     [ Salta ]
```

- **Aggiorna**: apre nel browser la pagina dell'ultima release e chiude il pannello. Al prossimo avvio, se la versione è ancora vecchia, l'avviso torna.
- **Dopo**: chiude il pannello; torna al prossimo avvio.
- **Salta**: la versione viene ricordata nelle impostazioni; per quella non si chiede più. Quando esce la successiva, l'avviso torna.
- Se GitHub non risponde, non compare niente.
- Il blocco del multigiocatore non cambia: con una versione vecchia non si gioca online, anche se l'avviso è stato saltato.
- Testi nelle cinque lingue; da tastiera: frecce e Invio, Esc = *Dopo*.

### 7.3 Trasferimento dei dati
- In **Opzioni**, solo quando si aprono dal **titolo**, c'è un tasto **Trasferisci dati**. Dalla pausa e dal multigiocatore no: una partita aperta riscriverebbe i salvataggi subito dopo il trasferimento. Apre una finestra con due scelte: **Invia da qui** e **Ricevi qui**.
- **Invia** (vecchio dispositivo): compare un codice di **8 cifre**, per esempio `4821 0937`, con la scritta "Sul nuovo dispositivo: Opzioni → Trasferisci dati → Ricevi, e scrivi questo codice. Stessa Wi-Fi." e il tempo che resta, per esempio "Valido ancora 9:42".
- **Il codice vale una volta sola e per 10 minuti** da quando compare. Dopo un trasferimento riuscito, o allo scadere, non funziona più.
- **Allo scadere** il vecchio dispositivo controlla se il trasferimento è avvenuto. Se no, mostra un errore: "Il codice è scaduto: i dati non sono stati trasferiti." con due tasti, **Esci** e **Riprova**. *Riprova* genera un codice nuovo, valido altri 10 minuti.
- Si può annullare in ogni momento; annullare non cancella niente.
- **Ricevi** (nuovo dispositivo): si scrivono le 8 cifre (con la tastiera a schermo su telefono). Se il codice è sbagliato, scaduto o già usato, o il vecchio dispositivo non risponde, compare un errore con **Esci** e **Riprova** (*Riprova* fa riscrivere il codice). Se su questo dispositivo c'è già una partita in corso, prima appare "La partita in corso qui verrà sostituita. Continuare?".
- **Cosa passa**: la partita in corso e i record. Le opzioni (lingua, volume, schermo, effetto) restano di ciascun dispositivo.
- **Record**: si tiene il meglio dei due dispositivi (punteggio più alto, giro più alto); partite giocate e sorsi bevuti si sommano.
- **Conferma**: il nuovo riceve i dati, controlla che siano integri e leggibili, li salva, li rilegge dal disco e solo allora manda l'OK con il controllo dei dati. Il vecchio, ricevuto un OK che combacia, **cancella** partita e record e mostra "Dati trasferiti. Su questo dispositivo sono stati cancellati." Il nuovo mostra "Dati ricevuti". Tornando al titolo, *Continua* compare sul nuovo e sparisce sul vecchio.
- **Se qualcosa va storto** (connessione caduta, codice sbagliato, tempo scaduto, versioni diverse): il vecchio **non cancella niente**. Nel caso raro in cui il nuovo abbia salvato ma l'OK non arrivi, i dati restano su entrambi: meglio un doppione che una perdita.
- Entrambi i dispositivi devono avere la **stessa versione** del gioco; altrimenti un messaggio chiaro dice di aggiornare.
- **Dentro il codice**: le ultime due parti dell'indirizzo in rete locale del vecchio dispositivo (le prime due il nuovo le prende dal proprio, perché sono sulla stessa rete di casa), la porta e un numero a caso che rende il codice diverso ogni volta. Solo cifre: niente lettere che si confondono, uguale in tutte le lingue, facile da dettare. Solo un collegamento per volta.

### 7.4 Android e iPhone
- Schermo orizzontale e intero, nome **Bisca**, icona dal disegno del gioco.
- **Tocco**: un tocco vale un clic. Quello che sul PC compare passando col mouse (informazioni su jolly e carte) deve essere raggiungibile anche col tocco, e nessuna azione deve partire per sbaglio.
- **Tastiera a schermo** quando si scrive (nome, codice della stanza, indirizzo del server, codice del trasferimento).
- **Tasto Indietro** di Android = Esc (pausa, indietro, *Dopo* nell'avviso).
- Nelle Opzioni **non** c'è la riga Finestra/Schermo intero; F11 non serve.
- Il multigiocatore c'è come su PC. **Su iPhone** la ricerca delle stanze in rete locale probabilmente non trova niente (limite di iOS): si gioca tramite un server internet. Questo limite va scritto nel README.
- **iPhone**: l'app chiede il permesso "Rete locale" la prima volta che serve, con una frase che spiega perché.
- Prima di disinstallare l'app su telefono, conviene trasferire i dati: va detto nel README.

## 8. Come si costruisce la release

- Un file di GitHub Actions (`.github/workflows/release.yml`) parte quando si pubblica l'etichetta `v1.4` (e si può lanciare a mano per una prova, senza release).
- **Windows** (macchina Windows di GitHub): test, `bisca.love`, `Bisca.exe`, zip portatile, installer con Inno Setup, come fa `build.ps1` oggi.
- **Android** (macchina Linux): APK ufficiale di LÖVE 11.5 per i giochi + `bisca.love` + nome, icone, identificativo `io.github.matteocallegari26.bisca`, orientamento orizzontale; firma con la chiave dai segreti del repository.
- **iPhone** (macchina Mac): progetto Xcode di LÖVE 11.5 per iOS, gioco dentro l'app, stesso identificativo, icone, permesso "Rete locale", senza firma → `Bisca-1.4.ipa`. In più una prova: l'app avviata nel simulatore iPhone e una foto dello schermo salvata tra i risultati.
- **Numero di versione** dentro le app, preso da `src/version.lua`: Android `versionName` 1.4 e `versionCode` 104 (major × 100 + minor, deve crescere a ogni release), iPhone 1.4.
- **Windows su GitHub**: se la macchina di GitHub non riesce ad aprire la finestra del gioco per la prova finale di `build.ps1` (non ha scheda video), quella prova si salta lì e si fa qui sui file scaricati.
- **Release**: in bozza, titolo "Bisca 1.4", note prese dalla sezione 1.4 del CHANGELOG, tutti i file allegati.
- I file di LÖVE si scaricano dalle release ufficiali di `love2d/love` e si controllano con la loro impronta (SHA-256) scritta nello script.

### La chiave Android
- La crea l'utente nel suo terminale con un comando preparato (la password la sceglie e la scrive lui). Il file resta fuori dal repository, va conservato con una copia: senza quella, le versioni successive non si installano sopra.
- L'utente la mette nei segreti del repository con `gh secret set` (anche qui la password la scrive lui).

## 9. Prove prima di pubblicare

- Tutti i test automatici, più quelli nuovi: confronto delle versioni e logica di *Salta*; codice del trasferimento (codifica e decodifica, solo cifre, errori); trasferimento completo tra due istanze sul PC, compresi i casi "connessione caduta" (niente cancellato), "versione diversa", "codice già usato" e "codice scaduto dopo 10 minuti" (errore con Esci e Riprova, Riprova dà un codice nuovo).
- Una **modalità telefono simulata** sul PC (argomento da riga di comando) per provare tocco e Opzioni da telefono e per fare gli screenshot.
- Giro di screenshot nelle cinque lingue: avviso, tasto GitHub, finestre del trasferimento, Opzioni su telefono; nessun testo tagliato.
- File scaricati dalla release in bozza:
  - exe e zip portatile su questo PC, rete con più copie come per la 1.3;
  - installer: aggiornamento dalla 1.3 sul PC dell'utente, nel suo terminale (permesso dato in chat il 2026-12-14: "prova tutto sul mio pc"), controllando che salvataggi e partita in corso restino;
  - trasferimento tra la copia installata e quella portatile sul PC, e tra il PC e l'emulatore Android;
  - `.apk` nell'emulatore Android del PC: si installa, parte, icona e nome giusti, tocco, tastiera a schermo, controllo della versione, trasferimento PC → emulatore;
  - `.ipa`: foto del simulatore dal Mac di GitHub. Una prova su un iPhone vero non è possibile: va detto chiaramente nella release.
- Solo dopo: release pubblicata come "Latest".
- **Ordine**: ramo → merge su `main` → push → etichetta `v1.4` → release in bozza da GitHub Actions → prove → pubblicazione.

## 10. Rischi noti

- **iPhone non provato su un telefono vero**: l'app potrebbe avere problemi che il simulatore non mostra.
- **Controllo della versione su iPhone**: se la chiamata al sistema non riesce, la versione risulta "non nota" (si gioca online solo con la stessa versione, come già oggi senza internet) e l'avviso non compare.
- **Trasferimento**: non funziona se i due dispositivi non condividono le prime due parti dell'indirizzo (raro in casa) o se la Wi-Fi isola i dispositivi tra loro (frequente nelle reti ospiti e di scuole o uffici). In questi casi compare l'errore con Riprova, e niente viene cancellato.
- **Android**: alcuni telefoni scartano gli avvisi broadcast in rete locale; Play Protect può avvisare che l'app non viene dal Play Store; i telefoni con pagine di memoria da 16 KB potrebbero non avviare le librerie di LÖVE 11.5.
- **Simulatore iPhone sui Mac di GitHub**: le librerie di LÖVE 11.5 potrebbero non esserci per il simulatore sui Mac con processore Apple; in quel caso la prova si fa su un Mac Intel di GitHub o si salta, dicendolo.

## 11. Lasciato a chi costruisce

- Posizioni e misure esatte di pannelli e tasti, dentro lo stile esistente.
- Come rendere raggiungibili col tocco le informazioni oggi mostrate al passaggio del mouse (tocco prolungato, primo tocco che seleziona, ecc.), purché nessuna azione parta per sbaglio.
- Il formato dei messaggi del trasferimento, riusando il collegamento affidabile già usato dal multigiocatore.
- Come scegliere l'indirizzo di rete giusto da mettere nel codice quando il dispositivo ne ha più di uno.

## 12. Cosa servirà dall'utente

- Creare la chiave Android e metterla nei segreti (comandi pronti, password sua).
- Per l'iPhone non c'è niente da provare sul suo PC: si vede solo la foto del simulatore dal Mac di GitHub.

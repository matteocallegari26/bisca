# Novità di Bisca

Per ogni versione: cosa è stato aggiunto, cosa è cambiato e cosa è stato tolto.

## 1.4 (14 dicembre 2026)

### Aggiunto

- **Bisca su Android**: un file `.apk` da installare sul telefono, con il nome e l'icona del gioco. Si gioca col dito: tocchi una carta per sceglierla e di nuovo per tirarla; quando c'è da scrivere compare la tastiera del telefono, e il tasto Indietro fa da Esc.
- **Bisca su iPhone e iPad**: un file `.ipa` non firmato, da installare con AltStore o Sideloadly. È stato provato solo nel simulatore, non ancora su un iPhone vero.
- **Trasferisci dati**, nelle Opzioni del titolo: sposti la partita in corso e i record su un altro dispositivo. Sul vecchio premi *Invia da qui* e compare un codice di 8 cifre, che vale una volta sola e per 10 minuti; sul nuovo premi *Ricevi qui* e lo scrivi. Il nuovo controlla e salva i dati, e solo allora il vecchio li cancella: se qualcosa va storto non si perde niente. Del record si tiene il meglio dei due, partite e sorsi si sommano. Funziona tra PC, Android e iPhone in ogni direzione, sulla stessa Wi-Fi.
- **Avviso di aggiornamento**: all'avvio, se su GitHub c'è una versione più nuova, compare "È uscita una nuova versione!" con *Aggiorna* (apre la pagina da cui scaricarla), *Dopo* (te lo richiede al prossimo avvio) e *Salta* (per questa versione non lo chiede più, per la successiva sì).
- **Tasto GitHub** in basso a sinistra nel titolo, accanto al numero di versione: apre la pagina del gioco. L'icona è un ramo di codice in pixel art.

### Modificato

- **Il controllo dell'ultima versione parte all'avvio**, anche mentre scegli la lingua, e ora funziona anche su Android e iPhone.
- **Multigiocatore: serve la 1.4 per tutti**, anche per chi tiene acceso il server. PC, Android e iPhone giocano insieme nelle stesse stanze.
- Su telefono le Opzioni non hanno la riga Schermo (il gioco è sempre a tutto schermo), i suggerimenti compaiono sopra il dito e su iPhone il titolo non ha *Esci*.
- **Le release le prepara GitHub Actions**: installer, zip portatile, APK, IPA e `bisca.love` escono tutti dallo stesso script.
- **17 dicembre: APK e IPA corretti.** Su molti telefoni, pochi secondi dopo l'avvio, il nero si allargava fino a coprire tutto lo schermo: gli effetti grafici facevano conti troppo grandi per la precisione del telefono. Se avevi già installato l'APK o l'IPA, installa quello nuovo sopra: partita e record restano.

### Tolto

- Niente.

## 1.3 (10 dicembre 2026)

### Aggiunto

- **Il potere dell'Asso di Denari**: quando lo tiri scegli tu se è la carta più alta del gioco, sopra il Re di Denari, o la più bassa, sotto l'Asso di Bastoni. O prendi di sicuro o non prendi, niente vie di mezzo. Vale contro i bot e in multigiocatore.
- **I tasti "Più bassa" e "Più alta"**: escono appena sopra le carte quando tiri l'asso. Finché non scegli la carta resta in mano e puoi ancora tirarne un'altra. Da tastiera: freccia sinistra e freccia destra.
- **Un segno sulla carta**: una volta giocato, sull'asso c'è una freccia in su o in giù, così tutti vedono che cosa è stato scelto.
- **Nella mano da una carta**, se la tua è l'Asso di Denari, quando tocca a te si scopre e scegli.
- **Anche i bot lo usano**: lo giocano alto quando devono prendere e basso quando non devono.

### Modificato

- **Il Re di Denari non è più imbattibile**: lo batte l'Asso di Denari giocato come carta più alta.
- Gli altri tre assi restano i più deboli del loro seme, sotto il 2. Adesso è scritto anche nelle regole dentro il gioco, nelle cinque lingue.
- Se scade il tempo con La Fretta o in multigiocatore, anche la scelta dell'asso viene fatta al posto tuo.
- **Multigiocatore: serve la 1.3 per tutti**, anche per chi tiene acceso il server.

### Tolto

- Niente.

## 1.2 (10 dicembre 2026)

### Aggiunto

- **Anche i bot hanno 5 vite**, segnate accanto al ritratto, e le perdono come te: una per ogni presa di differenza.
- **I bot vengono eliminati**: chi arriva a 0 lascia il tavolo per il resto del giro. Al giro dopo si siede un altro con 5 vite, gli altri tengono quelle che hanno.
- **Tavolo ripulito**: se li elimini tutti a metà giro arrivano subito nuovi sfidanti e si continua.
- **L'ultimo a parlare ha un numero vietato**, in ogni mano, contro i bot e in multigiocatore: il mazziere non può dire quello che porta la somma delle previsioni pari alle carte in mano. Con 5 carte, se gli altri hanno detto 4, non può dire 1. Il numero è spento e c'è scritto perché.
- **In multigiocatore serve l'ultima versione uscita su GitHub**: il gioco controlla quando apri il multigiocatore e, se la tua è vecchia, ti ferma e ti porta a scaricare quella nuova. Se GitHub non risponde (rete locale senza internet) si gioca lo stesso, ma in una stanza entrano solo copie con la stessa versione.

### Modificato

- **Nella mano da una carta si dice solo "Prendo" o "Non prendo".** Se nessuno prende l'ultimo non può prendere; se almeno uno prende l'ultimo deve prendere.
- **Il Notaio**: il numero vietato ora c'è sempre, ma con lui il mazziere sei sempre tu e quindi tocca a te in ogni mano.
- **Multigiocatore: serve la 1.2 per tutti**, anche per chi tiene acceso il server.
- **La vita del matto contro i bot è una sola per tutto il tavolo**: va al primo che arriva a 0, tu o un bot, come in multigiocatore. Prima toccava sempre a te. Se la prende un bot, la tua partita finisce la prima volta che arrivi a 0.
- **Schermi con il ridimensionamento di Windows (125%, 150%…)**: il gioco usa tutti i pixel dello schermo. Prima Windows lo ingrandiva da sé: a schermo intero era sfocato e le finestre grandi uscivano dai bordi.
- La finestra iniziale non è più larga quanto lo schermo.
- **Icona di Bisca nell'eseguibile**: in Esplora file, all'avvio e nella barra di Windows c'è la coppa, non più il cuore di LÖVE, e il nome è "Bisca", non più "LÖVE 11.5".
- Regole dentro il gioco aggiornate, nelle cinque lingue. Le partite salvate con la 1.0 e la 1.1 continuano: i bot ripartono da 5 vite.
- Il README è in inglese, con le schermate in inglese.

### Tolto

- Niente.

## 1.1 (10 dicembre 2026)

### Aggiunto

- **Vita del matto**: il primo che arriva a 0 vite torna in gioco con 1. Vale una volta sola per partita, contro i bot e in multigiocatore; se i primi cadono nella stessa mano, tornano tutti. La si riconosce dal cuore viola e oro.
- **Scala dei semi** in un angolo del tavolo: Denari › Coppe › Spade › Bastoni. Con il boss Il Rovescio si ribalta anche lei. Passandoci sopra con il mouse compare la spiegazione.

### Modificato

- Contro i bot la partita non finisce più la prima volta che arrivi a 0 vite, ma la seconda.
- Regole dentro il gioco aggiornate, nelle cinque lingue.
- **Multigiocatore: serve la 1.1 per tutti**, anche per chi tiene acceso il server. Le copie con la 1.0 non possono entrare nelle stanze della 1.1.
- Corretto un errore: lasciando una partita contro i bot durante la previsione ed entrando in una partita in rete, sul tavolo restavano i pulsanti "Quante prese farai?".

### Tolto

- Niente.

## 1.0 (10 dicembre 2026)

### Aggiunto

- Partita senza fine contro i bot: previsioni, prese, punti (fiches × molt) e record da battere.
- 5 vite, 22 jolly da comprare nel negozio, 8 boss che cambiano le regole, un bot in più a ogni boss battuto.
- La mano da una carta "sulla fronte".
- Multigiocatore da 2 a 8 persone in rete locale e via internet, con stanze pubbliche e private.
- Cinque lingue: italiano, English, Français, Español, Deutsch.
- Installer per Windows che aggiorna il gioco senza disinstallarlo, e versione portatile. I salvataggi restano.

### Modificato

- Grafica ridisegnata al doppio della definizione rispetto alla V0.1: 1920×1080, fino a 3840×2160.
- La voce "Gioca" del menu è diventata "Gioca offline", accanto a "Multigiocatore".

### Tolto

- I bordi curvi dello schermo: ora è piatto.

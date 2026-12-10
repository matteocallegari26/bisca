# Giocare via internet: il server

In **rete locale** (stesso Wi-Fi o stesso cavo) non serve nessun server: chi crea la stanza ospita la partita dal proprio PC e gli altri la trovano da soli.

Per giocare **via internet** serve un computer acceso che tenga l'elenco delle stanze e faccia da arbitro. Il programma è il gioco stesso, avviato con `--server`: niente finestra del gioco, solo una console che dice quanta gente c'è.

## Accenderlo

**Windows**, dalla cartella di Bisca: doppio clic su `server.bat`, oppure

```powershell
.\Bisca.exe --server
```

**Linux** (per esempio un piccolo server a noleggio), con [LÖVE 11.5](https://love2d.org) e il file `bisca.love` della release:

```bash
love bisca.love --server
```

La porta è la **47650 UDP**. Per usarne un'altra si scrive dopo: `--server 5000`.

Alla prima accensione Windows può chiedere il permesso per la rete: va concesso, altrimenti nessuno riesce a entrare.

## Farlo raggiungere dagli altri

- **PC di casa:** sul router va aperta la porta 47650 **UDP** verso quel PC ("port forwarding" o "server virtuale"). Agli amici si dà l'indirizzo IP pubblico di casa.
- **Server a noleggio:** basta aprire la 47650 UDP nel firewall.

## Collegarsi

Nel gioco: **Multigiocatore → Internet**, e si scrive l'indirizzo, per esempio `203.0.113.7` oppure `gioco.esempio.it:5000`. Il gioco se lo ricorda.

Per dare a tutti un indirizzo già scritto, si mette in `src/net/ports.lua` alla voce `server` e si rifà la build.

## Aggiornarlo

Il server e i giochi devono avere la stessa versione: chi ne ha un'altra riceve l'avviso e non entra. A ogni nuova release si ferma il server, si sovrascrive la cartella e si riavvia `server.bat`.

## Cosa fa e cosa no

- Tiene fino a 500 stanze e 1024 collegamenti.
- Decide lui le carte e controlla ogni mossa: un gioco modificato non può vedere le carte degli altri né barare sui turni.
- Non ha account né password, e non salva nulla su disco. Il traffico non è cifrato: nei nomi non vanno scritti dati personali.
- Dopo 8 codici sbagliati da uno stesso indirizzo, blocca i tentativi per un minuto.
- Se si spegne, le partite in corso si perdono.

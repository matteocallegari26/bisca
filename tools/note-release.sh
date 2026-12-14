#!/usr/bin/env bash
# Note della release X.Y: la sezione del CHANGELOG (i titoli ### diventano ##)
# e la parte "Download" con i cinque file.  Uso: tools/note-release.sh 1.4
set -euo pipefail
cd "$(dirname "$0")/.."
V=${1:?serve la versione, per esempio 1.4}

section=$(awk -v v="$V" 'index($0, "## " v " ") == 1 { on = 1; next } on && /^## / { exit } on { print }' CHANGELOG.md)
[ -n "$section" ] || { echo "ERRORE: nel CHANGELOG non c'è la $V" >&2; exit 1; }
# titoli ### → ##, senza righe vuote all'inizio e alla fine
printf '%s\n' "$section" | sed -E 's/^### /## /' | awk 'NF { for (; blank > 0; blank--) print ""; print; seen = 1; next } seen { blank++ }'

cat <<EOF

---

## Download

- **\`BiscaSetup.exe\`**: installer per Windows 10/11 a 64 bit. Se Bisca c'è già, la aggiorna.
- **\`Bisca-$V-portatile.zip\`**: Windows senza installazione. Estrai la cartella e avvia \`Bisca.exe\`; per aggiornare, estraila sopra quella vecchia.
- **\`Bisca-$V.apk\`**: Android. Aprilo dal telefono e, quando lo chiede, permetti l'installazione di app da questa fonte. Le versioni successive si installano sopra.
- **\`Bisca-$V.ipa\`**: iPhone e iPad. Non è firmato: si installa con [AltStore](https://altstore.io) o [Sideloadly](https://sideloadly.io) e il tuo Apple ID (con un account gratuito va reinstallato ogni 7 giorni).
- **\`bisca.love\`**: serve solo per accendere un server su Linux ([guida](https://github.com/matteocallegari26/bisca/blob/main/docs/server.md)).

Partita in corso, record e opzioni restano dopo l'aggiornamento. Per spostare partita e record su un altro dispositivo: **Opzioni → Trasferisci dati** (stessa Wi-Fi).

> L'installer non è firmato digitalmente: Windows SmartScreen può mostrare "Windows ha protetto il PC". Clicca **Ulteriori informazioni → Esegui comunque**.
>
> Su Android, Play Protect può avvisare che l'app non viene dal Play Store: scegli **Installa comunque**.

Le novità di tutte le versioni: [CHANGELOG.md](https://github.com/matteocallegari26/bisca/blob/main/CHANGELOG.md).
EOF

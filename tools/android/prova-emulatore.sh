#!/usr/bin/env bash
# Prova dell'APK in un emulatore Android, su GitHub Actions (macchina Linux).
# Questa macchina fa da "PC" e l'emulatore da telefono:
#   1. il gioco si installa e parte (log: il controllo dell'ultima versione);
#   2. Opzioni senza la riga Schermo; il tasto Indietro fa da Esc;
#   3. trasferimento PC -> telefono con il codice di 8 cifre;
#   4. multigiocatore tra piattaforme: il PC apre una stanza su un server e il
#      telefono ci entra; quando sono in due la partita comincia.
# Si tocca lo schermo come farebbe una persona: coordinate del gioco (480x270)
# convertite in quelle dello schermo. Foto e log in dist/android-prova/.
# Uso: tools/android/prova-emulatore.sh  (con adb collegato all'emulatore,
# dist/Bisca-X.Y.apk e build/bisca.love, il comando "love" e xvfb-run)
set -uo pipefail
cd "$(dirname "$0")/../.."
ROOT=$PWD
OUT=$ROOT/dist/android-prova
rm -rf "$OUT"; mkdir -p "$OUT"
PKG=io.github.matteocallegari26.bisca
APK=$(ls dist/Bisca-*.apk | head -1)
PC=10.0.2.2            # questa macchina vista dall'emulatore
PORT=47755             # server internet della prova
ok=0; no=0
check() {   # descrizione comando...
  local what=$1; shift
  if "$@" > /dev/null 2>&1; then echo "OK: $what"; ok=$((ok + 1)); else echo "NO: $what"; no=$((no + 1)); fi
}
shot() { adb exec-out screencap -p > "$OUT/$1.png"; echo "foto: $1"; }
waitfor() {   # file testo secondi
  local i; for ((i = 0; i < $3; i++)); do grep -q "$2" "$1" 2>/dev/null && return 0; sleep 1; done; return 1
}
kill_all() { for p in ${PIDS:-}; do kill "$p" 2>/dev/null; done; }
trap kill_all EXIT
PIDS=""

echo "love: $(love --version 2>&1 | head -1)"
adb install -r "$APK" || { echo "NO: installazione"; exit 1; }
# niente avviso di sistema "Viewing full screen" sopra il gioco
adb shell settings put secure immersive_mode_confirmations confirmed || true
# la tastiera a schermo dell'emulatore, senza scheda video, perde i tasti (Timeout waiting for IME):
# si spegne e i tasti arrivano diretti al gioco (che la tastiera si apra lo dice il log: showSoftInput)
for ime in $(adb shell ime list -s | tr -d '\r'); do adb shell ime disable "$ime" > /dev/null; done
adb logcat -c
adb shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1 > /dev/null
logwait() {   # testo secondi: aspetta una riga nel log del telefono
  local i; for ((i = 0; i < $2; i += 3)); do adb logcat -d | grep -q "$1" && return 0; sleep 3; done; return 1
}
check "il gioco ha finito di caricare (senza scheda video è lento)" logwait "Bisca: pronto" 300
sleep 5

# misura vera della finestra del gioco: l'ultima che SDL scrive nel log
size() {   # se nel log non c'è (log svuotato), resta la misura di prima
  local w h
  read -r w h < <(adb logcat -d | sed -nE 's/.*SDL.*Window size: ([0-9]+)x([0-9]+).*/\1 \2/p' | tail -1)
  if [ -n "$w" ]; then SW=$w; SH=$h; fi
}
size; echo "finestra del gioco: ${SW}x${SH}"
check "il gioco è in orizzontale" test "${SW:-0}" -gt "${SH:-0}"
adb shell dumpsys window | grep -E "mCurrentFocus|mFocusedApp" | head -2
tap() {   # x y nel gioco (la finestra può cambiare: tastiera a schermo)
  size
  local p; p=$(awk -v gx="$1" -v gy="$2" -v W="$SW" -v H="$SH" 'BEGIN {
    s = (W / 480 < H / 270) ? W / 480 : H / 270
    printf "%d %d", (W - 480 * s) / 2 + gx * s, (H - 270 * s) / 2 + gy * s }')
  adb shell input tap $p; sleep 2
}
key() { adb shell input keyevent "$@"; sleep 2; }
# scrive un carattere alla volta: l'emulatore senza scheda video perde i tasti mandati di fila
typeslow() { local s=$1 i; for ((i = 0; i < ${#s}; i++)); do adb shell input text "${s:i:1}"; sleep 0.5; done; sleep 1; }

# 1. avvio e prima scelta della lingua (Italiano, la prima)
shot 01-avvio
check "il gioco è in esecuzione" adb shell pidof "$PKG"
tap 240 95
sleep 3
shot 02-titolo
adb logcat -d > "$OUT/logcat.txt"
check "controllo dell'ultima versione via internet (log)" grep -q "Bisca: ultima versione" "$OUT/logcat.txt"

# 1b. Android cambia impostazioni mentre si gioca (tema scuro, grandezza del
#     testo): il gioco deve restare aperto, senza ripartire da capo (LÖVE non
#     regge un secondo avvio: "Failed to initialize filesystem: already initialized").
PID=$(adb shell pidof "$PKG" | tr -d '\r')
N=$(adb logcat -d | wc -l)   # (non si svuota il log: serve a size)
adb shell cmd uimode night yes; sleep 3
adb shell settings put system font_scale 1.15; sleep 3
adb shell cmd uimode night no; adb shell settings put system font_scale 1.0; sleep 3
adb logcat -d | tail -n +$((N + 1)) > "$OUT/logcat-impostazioni.txt"
check "tema scuro e testo grande: il gioco resta aperto" test "$(adb shell pidof "$PKG" | tr -d '\r')" = "$PID"
check "tema scuro e testo grande: il gioco non riparte da capo" \
  bash -c "! grep -qE 'already initialized|SDL *: onCreate\(\)' '$OUT/logcat-impostazioni.txt'"
shot 02b-dopo-impostazioni

# 2. Opzioni e tasto Indietro
tap 240 175
shot 03-opzioni
key 4
shot 04-indietro-titolo

# 3. trasferimento PC -> telefono
mkdir -p build/invio
cp -R src build/invio/
cat > build/invio/conf.lua <<'EOF'
function love.conf(t) t.identity = "BiscaProvaPC"; t.window = false
  t.modules.window = false; t.modules.graphics = false; t.modules.audio = false; t.modules.sound = false end
EOF
cat > build/invio/main.lua <<'EOF'
-- Il "vecchio dispositivo": ha una partita e dei record, li manda col codice.
local ip, codeFile = arg[#arg - 1], arg[#arg]
function love.load()
  io.stdout:setvbuf("no")
  local Save = require("src.save"); local Serialize = require("src.core.serialize"); local Run = require("src.core.run")
  Save.prefix = "vecchio-"
  Save.writeText("run", Serialize.encode(Run.new{seed = 77}:serialize()))
  Save.write("record", {bestScore = 1234, bestGiro = 6, runs = 9, sorsi = 4})
  S = require("src.net.transfer").sender{ip = ip, prefix = "vecchio-"}
  print("PC: stato " .. S.state .. ", codice " .. tostring(S.code))
  local f = io.open(codeFile, "w"); f:write(S.code or ""); f:close()
  T0 = love.timer.getTime()
end
function love.update()
  S:update()
  if (S.state ~= "waiting" and S.state ~= "sending") or love.timer.getTime() - T0 > 120 then
    local Save = require("src.save"); Save.prefix = "vecchio-"
    print("PC: fine, stato " .. S.state .. " " .. tostring(S.errKey) .. ", partita rimasta sul PC: " .. tostring(Save.readText("run") ~= nil))
    love.event.quit(0)
  end
  love.timer.sleep(0.01)
end
EOF
rm -f "$OUT/codice.txt"
love build/invio "$PC" "$OUT/codice.txt" > "$OUT/pc-invio.log" 2>&1 &
PIDS="$PIDS $!"
waitfor "$OUT/pc-invio.log" "codice" 20
CODE=$(cat "$OUT/codice.txt" 2>/dev/null)
echo "codice del PC: $CODE"
tap 240 175                # Opzioni
tap 198 214                # Trasferisci dati
shot 05-trasferisci
tap 303 144                # Ricevi qui: il campo si apre con la tastiera
shot 06-campo
check "si apre la tastiera del telefono (log)" logwait "showSoftInput" 10
typeslow "$CODE"
shot 07-codice-scritto
key 66                     # Invio
sleep 8
shot 08-ricevuto
check "PC: dati mandati e cancellati dal PC" waitfor "$OUT/pc-invio.log" "fine, stato done nil, partita rimasta sul PC: false" 30
key 4                      # chiude "Dati ricevuti"
key 4                      # chiude le Opzioni
shot 09-titolo-continua

# 4. multigiocatore: server e stanza sul PC, il telefono entra
love build/bisca.love --server "$PORT" > "$OUT/pc-server.log" 2>&1 &
PIDS="$PIDS $!"
sleep 3
ALSOFT_DRIVERS=null SDL_AUDIODRIVER=dummy xvfb-run -a love build/bisca.love --netplay host:2 --address "127.0.0.1:$PORT" \
  > "$OUT/pc-oste.log" 2>&1 &
PIDS="$PIDS $!"
check "PC: stanza creata sul server" waitfor "$OUT/pc-oste.log" "stanza" 60
tap 240 150                # Multigiocatore (con Continua i tasti scendono)
sleep 3
shot 10-multigiocatore
tap 151 91                 # Internet
tap 108 112                # indirizzo del server
key $(printf '67 %.0s' $(seq 1 40))
typeslow "$PC:$PORT"
key 66
sleep 6
shot 11-stanze
tap 425 67                 # Entra nella prima stanza
sleep 10
shot 12-stanza
check "PC: il telefono è entrato nella stanza (2 giocatori)" waitfor "$OUT/pc-oste.log" "2 giocatori" 30
sleep 15
shot 13-partita
adb logcat -d > "$OUT/logcat.txt"
grep -iE "lua|love|bisca|error" "$OUT/logcat.txt" | grep -v "^--------- " | tail -40

echo "prova Android: $ok OK, $no NO"
[ "$no" -eq 0 ]

#!/usr/bin/env bash
# Pacchetto Android di Bisca. Si riconfeziona l'APK ufficiale di LÖVE 11.5 per
# i giochi ("embed"), come indica LÖVE: dentro ci vanno il gioco, il nome, le
# icone e la firma. Non si compila codice nativo.
#
# Uso (Linux, per esempio GitHub Actions):  VERSION=1.4 tools/android/build-apk.sh
# Servono: build/bisca.love e build/icons/ (li fa build.ps1), Java e l'Android
# SDK (ANDROID_HOME, con build-tools).
# Firma: ANDROID_KEYSTORE_B64 (la chiave, in base64) e ANDROID_KEYSTORE_PASS,
# alias "bisca". Se mancano si usa una chiave di prova creata al volo: l'APK
# serve solo per provare (le versioni successive non si installerebbero sopra).
set -euo pipefail
cd "$(dirname "$0")/../.."
ROOT=$PWD

VERSION=${VERSION:?serve VERSION, per esempio VERSION=1.4}
PACKAGE=io.github.matteocallegari26.bisca
LOVE_URL=https://github.com/love2d/love-android/releases/download/11.5a/love-11.5-android-embed.apk
LOVE_SHA256=dcf71c1b54c5b5a09598ef1e6cf4852ced5e5e612de3d0f30cfdd39b5014e889
APKTOOL_URL=https://github.com/iBotPeaches/Apktool/releases/download/v2.11.1/apktool_2.11.1.jar
APKTOOL_SHA256=56d59c524fc764263ba8d345754d8daf55b1887818b15cd3b594f555d249e2db

fail() { echo "ERRORE: $*" >&2; exit 1; }

# versionCode: 1.4 → 104
major=${VERSION%%.*}; minor=${VERSION#*.}; minor=${minor%%.*}
CODE=$((major * 100 + minor))

[ -f build/bisca.love ] || fail "manca build/bisca.love (lo fa build.ps1)"
[ -f build/icons/icon-192.png ] || fail "mancano le icone in build/icons (lo fa build.ps1)"
[ -n "${ANDROID_HOME:-}" ] || fail "manca ANDROID_HOME"
BT=$(ls -d "$ANDROID_HOME"/build-tools/* | sort -V | tail -1)
echo "build-tools: $BT"

WORK=$ROOT/build/android
rm -rf "$WORK"; mkdir -p "$WORK" dist

# Scarica e controlla l'impronta SHA-256 (scritta qui sopra dopo la prima volta).
fetch() {
  local url=$1 file=$2 want=$3 got
  curl -fsSL --retry 3 -o "$file" "$url"
  got=$(sha256sum "$file" | cut -d' ' -f1)
  echo "impronta di $(basename "$url"): $got"
  if [ -n "$want" ]; then
    [ "$got" = "$want" ] || fail "impronta diversa da quella attesa ($want)"
  else
    echo "ATTENZIONE: impronta non ancora fissata nello script"
  fi
}
fetch "$LOVE_URL" "$WORK/love-embed.apk" "$LOVE_SHA256"
fetch "$APKTOOL_URL" "$WORK/apktool.jar" "$APKTOOL_SHA256"
apktool() { java -jar "$WORK/apktool.jar" "$@"; }

# 1. Si apre l'APK di LÖVE
S=$WORK/src
apktool d -f -o "$S" "$WORK/love-embed.apk"
M=$S/AndroidManifest.xml
Y=$S/apktool.yml
ORIG=$(grep -oP '<manifest[^>]*\spackage="\K[^"]+' "$M")
echo "pacchetto originale: $ORIG"

# 2. Il gioco
mkdir -p "$S/assets"
cp build/bisca.love "$S/assets/game.love"

# 3. Nome del pacchetto e versione (apktool.yml)
grep -qE '^ *renameManifestPackage:' "$Y" || fail "apktool.yml senza renameManifestPackage"
sed -i -E "s|^( *renameManifestPackage:).*|\1 $PACKAGE|" "$Y"
sed -i -E "s|^( *versionCode:).*|\1 '$CODE'|; s|^( *versionName:).*|\1 '$VERSION'|" "$Y"
# i "provider" e i permessi interni hanno un nome che deve essere solo nostro:
# due giochi LÖVE con lo stesso permesso non si installano sullo stesso telefono
sed -i "s|android:authorities=\"$ORIG|android:authorities=\"$PACKAGE|g" "$M"
sed -i -E "s|\"[A-Za-z0-9_.]+\.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION\"|\"$PACKAGE.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION\"|g" "$M"
# Bisca non usa il microfono
sed -i '/android.permission.RECORD_AUDIO/d' "$M"

# 4. Nome dell'app e schermo orizzontale
sed -i -E 's|android:label="[^"]*"|android:label="Bisca"|g' "$M"
if grep -q 'android:screenOrientation=' "$M"; then
  sed -i -E 's|android:screenOrientation="[^"]*"|android:screenOrientation="sensorLandscape"|g' "$M"
else
  fail "nel manifest non c'è android:screenOrientation"
fi

# 4b. Se Android cambia tema scuro, grandezza del testo, lingua o schermo touch
#     mentre il gioco è aperto, non deve ricreare la schermata: LÖVE non regge un
#     secondo avvio nello stesso processo e si chiuderebbe.
CONFIG="mcc|mnc|locale|touchscreen|keyboard|keyboardHidden|navigation|screenLayout|fontScale|uiMode|orientation|density|screenSize|smallestScreenSize|layoutDirection|colorMode"
grep -q "android:configChanges=" "$M" || fail "nel manifest non c'è android:configChanges"
sed -i -E "s#android:configChanges=\"[^\"]*\"#android:configChanges=\"$CONFIG\"#g" "$M"

# 5. Icone: quelle di LÖVE (anche le adattive di Android 8+) lasciano il posto
#    alle nostre, una per densità.
icons=$(grep -oP '<application[^>]*\sandroid:(round)?[iI]con="@\K[^"]+' "$M" | sort -u)
[ -n "$icons" ] || fail "nel manifest non c'è android:icon"
for ref in $icons; do
  type=${ref%%/*}; name=${ref#*/}
  echo "icona: $type/$name"
  find "$S/res" -path "$S/res/$type*" -name "$name.*" -print -delete
  for d in mdpi:48 hdpi:72 xhdpi:96 xxhdpi:144 xxxhdpi:192; do
    mkdir -p "$S/res/$type-${d%%:*}"
    cp "build/icons/icon-${d#*:}.png" "$S/res/$type-${d%%:*}/$name.png"
  done
done

# 6. Si richiude, si allinea e si firma
apktool b -o "$WORK/unsigned.apk" "$S"
"$BT/zipalign" -p -f 4 "$WORK/unsigned.apk" "$WORK/aligned.apk"
if [ -n "${ANDROID_KEYSTORE_B64:-}" ] && [ -n "${ANDROID_KEYSTORE_PASS:-}" ]; then
  printf "%s" "$ANDROID_KEYSTORE_B64" | tr -d " \r\n" | base64 -d > "$WORK/bisca.jks"
  ANDROID_KEYSTORE_PASS=$(printf "%s" "$ANDROID_KEYSTORE_PASS" | tr -d "\r\n")
  echo "firma con la chiave dei segreti del repository"
else
  echo "ATTENZIONE: chiave Android mancante, firmo con una chiave di prova: questo APK serve solo per provare."
  ANDROID_KEYSTORE_PASS=prova-$(head -c 12 /dev/urandom | base64 | tr -dc 'a-zA-Z0-9')
  keytool -genkeypair -keystore "$WORK/bisca.jks" -storetype PKCS12 -alias bisca -keyalg RSA -keysize 2048 \
    -validity 3650 -dname "CN=Bisca prova" -storepass "$ANDROID_KEYSTORE_PASS" -keypass "$ANDROID_KEYSTORE_PASS" -noprompt
fi
export ANDROID_KEYSTORE_PASS
APK=dist/Bisca-$VERSION.apk
"$BT/apksigner" sign --ks "$WORK/bisca.jks" --ks-key-alias bisca --ks-pass env:ANDROID_KEYSTORE_PASS \
  --key-pass env:ANDROID_KEYSTORE_PASS --out "$APK" "$WORK/aligned.apk"
rm -f "$WORK/bisca.jks"
"$BT/apksigner" verify --verbose "$APK" | head -5

# 7. Controllo finale: nome del pacchetto, versione e nome dell'app
if [ -x "$BT/aapt" ]; then badging=$("$BT/aapt" dump badging "$APK"); else badging=$("$BT/aapt2" dump badging "$APK"); fi
echo "$badging" | grep -E "^package:|^application-label:|^sdkVersion|^targetSdkVersion|^launchable-activity"
echo "$badging" | grep -q "package: name='$PACKAGE' versionCode='$CODE' versionName='$VERSION'" \
  || fail "nome del pacchetto o versione sbagliati"
echo "$badging" | grep -q "application-label:'Bisca'" || fail "il nome dell'app non è Bisca"
if echo "$badging" | grep -q "RECORD_AUDIO"; then fail "l'APK chiede ancora il microfono"; fi
if echo "$badging" | grep -q "org.love2d.android.DYNAMIC_RECEIVER"; then fail "permesso interno con il nome di LÖVE"; fi
# tutti i cambi di sopra (0x40007fff), così la schermata non viene ricreata
"$BT/aapt2" dump xmltree --file AndroidManifest.xml "$APK" | grep -q "configChanges.*=0x40007fff" \
  || fail "il gioco verrebbe ricreato quando Android cambia tema o testo"
echo "Fatto: $APK"

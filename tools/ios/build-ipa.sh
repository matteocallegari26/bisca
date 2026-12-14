#!/usr/bin/env bash
# Pacchetto iPhone di Bisca (non firmato: si installa con AltStore o Sideloadly).
# Si costruisce il progetto Xcode ufficiale di LÖVE 11.5 per iOS con dentro il
# gioco, il nome, le icone e il permesso "Rete locale". Poi una prova: l'app
# avviata nel simulatore, con il log e una foto dello schermo.
#
# Uso (macOS, per esempio GitHub Actions):  VERSION=1.4 tools/ios/build-ipa.sh
# Servono: build/bisca.love e build/icons/ (li fa build.ps1), Xcode, python3.
set -euo pipefail
cd "$(dirname "$0")/../.."
ROOT=$PWD

VERSION=${VERSION:?serve VERSION, per esempio VERSION=1.4}
BUNDLE_ID=io.github.matteocallegari26.bisca
LOCAL_NETWORK="Bisca uses the local network to play with friends and to transfer your saves."
SOURCE_URL=https://github.com/love2d/love/releases/download/11.5/love-11.5-ios-source.zip
SOURCE_SHA256=8a72a3239a4ae7092aa5087c86e5cb2dfc6ce808b1c189e2d4ea1b91db6cb035
LIBS_URL=https://github.com/love2d/love/releases/download/11.5/love-11.5-apple-libraries.zip
LIBS_SHA256=34b359cf82460fec08d04d85b2d7e8e26c9d5f0f60a921facb3ad8163c728036

fail() { echo "ERRORE: $*" >&2; exit 1; }
major=${VERSION%%.*}; minor=${VERSION#*.}; minor=${minor%%.*}
CODE=$((major * 100 + minor))

[ -f build/bisca.love ] || fail "manca build/bisca.love (lo fa build.ps1)"
[ -f build/icons/icon-1024.png ] || fail "mancano le icone in build/icons (lo fa build.ps1)"
WORK=$ROOT/build/ios
rm -rf "$WORK"; mkdir -p "$WORK" dist

fetch() {
  local url=$1 file=$2 want=$3 got
  curl -fsSL --retry 3 -o "$file" "$url"
  got=$(shasum -a 256 "$file" | cut -d' ' -f1)
  echo "impronta di $(basename "$url"): $got"
  if [ -n "$want" ]; then
    [ "$got" = "$want" ] || fail "impronta diversa da quella attesa ($want)"
  else
    echo "ATTENZIONE: impronta non ancora fissata nello script"
  fi
}
fetch "$SOURCE_URL" "$WORK/source.zip" "$SOURCE_SHA256"
fetch "$LIBS_URL" "$WORK/libs.zip" "$LIBS_SHA256"

# 1. Sorgente di LÖVE e librerie (al posto che dice il README del sorgente:
#    platform/xcode/ios/libraries)
mkdir -p "$WORK/src" "$WORK/libs"
unzip -q "$WORK/source.zip" -d "$WORK/src" -x '__MACOSX/*'
unzip -q "$WORK/libs.zip" -d "$WORK/libs" -x '__MACOSX/*'
LOVE=$(dirname "$(find "$WORK/src" -name love.xcodeproj -type d -not -path '*/__MACOSX/*' | head -1)")
[ -d "$LOVE" ] || fail "progetto Xcode di LÖVE non trovato"
LOVE=$(cd "$LOVE/../.." && pwd)           # la cartella principale del sorgente
echo "sorgente: $LOVE"
LIBDIR=$(find "$WORK/libs" -type d -name libraries -path "*iOS*" -not -path '*/__MACOSX/*' | head -1)
[ -n "$LIBDIR" ] || LIBDIR=$(find "$WORK/libs" -type d -name libraries -not -path '*/__MACOSX/*' | head -1)
[ -n "$LIBDIR" ] || fail "librerie per iOS non trovate nello zip"
echo "librerie: $LIBDIR"; ls "$LIBDIR" | head -20
rm -rf "$LOVE/platform/xcode/ios/libraries"
cp -R "$LIBDIR" "$LOVE/platform/xcode/ios/libraries"

# 2. LÖVE cerca il gioco come file .love dentro l'app: lo si controlla nel sorgente
grep -q 'ResourcesOfType:@"love"' "$LOVE/src/common/ios.mm" \
  || fail "in src/common/ios.mm non trovo dove LÖVE cerca il file .love: va controllato a mano"

# 3. Icone: ogni immagine dell'AppIcon di iPhone e iPad prende la nostra misura
ICONSET=$(find "$LOVE/platform/xcode" -name "*.appiconset" -type d -not -path '*/__MACOSX/*' | while read -r d; do
  grep -q '"iphone"' "$d/Contents.json" && echo "$d"; done | head -1)
[ -n "$ICONSET" ] || fail "AppIcon di iOS non trovato"
echo "icone: $ICONSET"
python3 - "$ICONSET" "$ROOT/build/icons" <<'PY'
import json, os, shutil, subprocess, sys
iconset, icons = sys.argv[1], sys.argv[2]
data = json.load(open(os.path.join(iconset, "Contents.json")))
for i, img in enumerate(data["images"]):
    size = float(img["size"].split("x")[0]); scale = int(img.get("scale", "1x").rstrip("x"))
    px = int(round(size * scale))
    name = img.get("filename") or "bisca-%d-%d.png" % (px, i)
    img["filename"] = name
    dst = os.path.join(iconset, name)
    mine = os.path.join(icons, "icon-%d.png" % px)
    if os.path.exists(mine):
        shutil.copyfile(mine, dst)
    else:   # misura che non abbiamo: dalla 1024
        subprocess.check_call(["sips", "-z", str(px), str(px), os.path.join(icons, "icon-1024.png"), "--out", dst],
                              stdout=subprocess.DEVNULL)
    print("  %s %s@%dx -> %d px" % (img.get("idiom"), img["size"], scale, px))
json.dump(data, open(os.path.join(iconset, "Contents.json"), "w"), indent=2)
PY

# 4. Si costruisce (per il telefono e per il simulatore) senza firma
xcodebuild -list -project "$LOVE/platform/xcode/love.xcodeproj" | sed -n '1,40p'
build() {   # sdk cartella
  xcodebuild -project "$LOVE/platform/xcode/love.xcodeproj" -target love-ios -configuration Release -sdk "$1" \
    SYMROOT="$WORK/$2" CODE_SIGNING_ALLOWED=NO CODE_SIGN_IDENTITY="" ONLY_ACTIVE_ARCH=NO \
    IPHONEOS_DEPLOYMENT_TARGET=12.0 PRODUCT_BUNDLE_IDENTIFIER="$BUNDLE_ID" build \
    > "$WORK/$2.log" 2>&1 || { tail -40 "$WORK/$2.log" >&2; return 1; }
  find "$WORK/$2" -maxdepth 2 -name "*.app" -type d | head -1
}

# Gioco, nome, versione, solo orizzontale, permesso "Rete locale"
finish() {   # app
  local app=$1 plist=$1/Info.plist pb=/usr/libexec/PlistBuddy
  cp build/bisca.love "$app/bisca.love"
  $pb -c "Set :CFBundleIdentifier $BUNDLE_ID" "$plist"
  for k in CFBundleDisplayName CFBundleName; do $pb -c "Delete :$k" "$plist" 2>/dev/null || true; $pb -c "Add :$k string Bisca" "$plist"; done
  $pb -c "Set :CFBundleShortVersionString $VERSION" "$plist" 2>/dev/null || $pb -c "Add :CFBundleShortVersionString string $VERSION" "$plist"
  $pb -c "Set :CFBundleVersion $CODE" "$plist" 2>/dev/null || $pb -c "Add :CFBundleVersion string $CODE" "$plist"
  for k in UISupportedInterfaceOrientations "UISupportedInterfaceOrientations~ipad"; do
    $pb -c "Delete :$k" "$plist" 2>/dev/null || true
    $pb -c "Add :$k array" "$plist"
    $pb -c "Add :$k:0 string UIInterfaceOrientationLandscapeRight" "$plist"
    $pb -c "Add :$k:1 string UIInterfaceOrientationLandscapeLeft" "$plist"
  done
  $pb -c "Delete :NSLocalNetworkUsageDescription" "$plist" 2>/dev/null || true
  $pb -c "Add :NSLocalNetworkUsageDescription string $LOCAL_NETWORK" "$plist"
  plutil -p "$plist" | grep -E "CFBundle(Identifier|DisplayName|ShortVersionString|Version)\"|NSLocalNetwork|Landscape"
}

APP=$(build iphoneos device) || fail "la build per iPhone non è riuscita"
echo "app: $APP"
finish "$APP"
rm -rf "$WORK/Payload"; mkdir -p "$WORK/Payload"
cp -R "$APP" "$WORK/Payload/Bisca.app"
IPA=$ROOT/dist/Bisca-$VERSION.ipa
rm -f "$IPA"
(cd "$WORK" && zip -qry "$IPA" Payload)
echo "Fatto: $IPA ($(du -h "$IPA" | cut -f1))"

# 5. Prova nel simulatore: si aspetta la fine del caricamento (lento, senza scheda video), log e foto.
#    Se non si riesce, lo si scrive e l'.ipa resta valida.
simulator() {
  local app dev
  app=$(build iphonesimulator simulator) || { echo "build per il simulatore non riuscita"; return 1; }
  finish "$app" > /dev/null
  codesign --force --sign - "$app"
  dev=$(xcrun simctl list devices available -j | python3 -c '
import json, sys
d = json.load(sys.stdin)["devices"]
print(next(x["udid"] for k, v in sorted(d.items(), reverse=True) if "iOS" in k for x in v if x["name"].startswith("iPhone")))')
  xcrun simctl boot "$dev" || true
  xcrun simctl bootstatus "$dev" -b
  xcrun simctl install "$dev" "$app"
  xcrun simctl launch --console-pty "$dev" "$BUNDLE_ID" > dist/ios-simulatore.log 2>&1 &
  local pid=$!
  local i; for ((i = 0; i < 200; i += 5)); do grep -q "Bisca: pronto" dist/ios-simulatore.log && break; sleep 5; done
  sleep 15
  xcrun simctl io "$dev" screenshot dist/ios-simulatore.png
  kill "$pid" 2>/dev/null || true
  xcrun simctl terminate "$dev" "$BUNDLE_ID" 2>/dev/null || true
  tail -20 dist/ios-simulatore.log
  grep -q "Bisca: ultima versione" dist/ios-simulatore.log
}
if simulator; then
  echo "SIMULATORE: il gioco è partito e ha controllato l'ultima versione"
else
  echo "SIMULATORE: prova non riuscita (l'.ipa è stata creata comunque)"
fi

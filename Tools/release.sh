#!/bin/zsh
# Baut MorpheusBattery als Release: mit Developer ID signiert, notarisiert, geheftet,
# als ZIP gepackt und für Sparkle signiert.
#
# Aufruf (im Projektordner):  Tools/release.sh            vollständig, mit Notarisierung
#                             Tools/release.sh --test     nur bauen und signieren
#
# Einmalig nötig:
#   xcrun notarytool store-credentials "MorpheusBattery" --apple-id <Apple-ID> --team-id 93NTP8X5WB
#   Sparkle-Schlüssel im Schlüsselbund, Konto „MorpheusBattery“ (generate_keys --account MorpheusBattery)

set -euo pipefail

ROOT=${0:A:h:h}
TEAM=93NTP8X5WB
PROFILE=MorpheusBattery
SPARKLE_ACCOUNT=MorpheusBattery
BUILD=$ROOT/build/release
DIST=$ROOT/build/dist
APP=$BUILD/Build/Products/Release/MorpheusBattery.app
export DEVELOPER_DIR=${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}
TEST=0
[[ ${1:-} == --test ]] && TEST=1

step() { print -P "\n%B▸ $1%b" }

step "Release bauen und mit Developer ID signieren"
rm -rf $BUILD
xcodebuild -project $ROOT/MorpheusBattery.xcodeproj -scheme MorpheusBattery -configuration Release -derivedDataPath $BUILD \
  CODE_SIGN_STYLE=Manual DEVELOPMENT_TEAM=$TEAM CODE_SIGN_IDENTITY="Developer ID Application" PROVISIONING_PROFILE_SPECIFIER="" \
  OTHER_CODE_SIGN_FLAGS="--timestamp" ENABLE_HARDENED_RUNTIME=YES CODE_SIGN_INJECT_BASE_ENTITLEMENTS=NO build -quiet
VERSION=$(/usr/libexec/PlistBuddy -c "Print CFBundleShortVersionString" $APP/Contents/Info.plist)
BUILDNR=$(/usr/libexec/PlistBuddy -c "Print CFBundleVersion" $APP/Contents/Info.plist)
echo "Version $VERSION (Build $BUILDNR)"

SIGN=(codesign -f -s "Developer ID Application" -o runtime --timestamp)

step "libimobiledevice signieren"
# Xcode kopiert die Programme und Bibliotheken nur als Ressourcen und signiert sie nicht.
# Erst die Bibliotheken, dann die Programme, die sie laden.
LIBI=$APP/Contents/Resources/libimobiledevice
for f in $LIBI/lib/*.dylib(N); do $SIGN $f; done
for f in $LIBI/bin/*(N.x); do $SIGN $f; done

step "Sparkle-Bestandteile signieren"
# Xcode signiert nur Sparkle.framework selbst, die Hilfsprogramme darin blieben ad hoc.
SPK=$APP/Contents/Frameworks/Sparkle.framework
$SIGN $SPK/Versions/B/XPCServices/Installer.xpc
$SIGN --preserve-metadata=entitlements $SPK/Versions/B/XPCServices/Downloader.xpc
$SIGN $SPK/Versions/B/Autoupdate
$SIGN $SPK/Versions/B/Updater.app
$SIGN $SPK

step "App neu signieren"
ENTS=$BUILD/MorpheusBattery.entitlements.plist
codesign -d --entitlements - --xml $APP > $ENTS 2>/dev/null || true
if [[ -s $ENTS ]]; then $SIGN --entitlements $ENTS $APP; else $SIGN $APP; fi

step "Signatur prüfen"
codesign --verify --deep --strict $APP
for x in $APP $APP/Contents/Library/LoginItems/MorpheusBatteryHelper.app $APP/Contents/PlugIns/MorpheusBatteryWidgetExtension.appex $APP/Contents/Resources/abt; do
  if [[ $(codesign -d --entitlements - --xml $x 2>/dev/null) == *get-task-allow* ]]; then
    echo "get-task-allow in ${x#$APP/}: nicht notarisierbar"; exit 1
  fi
done
for x in $SPK/Versions/B/Autoupdate $SPK/Versions/B/Updater.app $LIBI/bin/ideviceinfo; do
  [[ $(codesign -dv --verbose=4 $x 2>&1) == *"Authority=Developer ID Application"* ]] || { echo "nicht mit Developer ID signiert: ${x#$APP/}"; exit 1; }
done
echo "✓ Developer ID, Zeitstempel und Hardened Runtime"

mkdir -p $DIST
ZIP=$DIST/MorpheusBattery-$VERSION.zip
rm -f $ZIP
ditto -c -k --keepParent $APP $ZIP

if (( TEST )); then
  step "Fertig (Test: nicht notarisiert): $ZIP"
  exit 0
fi

step "Notarisieren"
xcrun notarytool submit $ZIP --keychain-profile $PROFILE --wait

step "Heften und neu packen"
xcrun stapler staple $APP
rm -f $ZIP
ditto -c -k --keepParent $APP $ZIP
spctl -a -vv $APP

step "Für Sparkle signieren"
SPARKLE_BIN=$(ls -d $BUILD/SourcePackages/artifacts/sparkle/Sparkle/bin)
SIGNATURE=$($SPARKLE_BIN/sign_update --account $SPARKLE_ACCOUNT $ZIP)
echo "$SIGNATURE"
echo "$VERSION $BUILDNR $SIGNATURE" > $DIST/MorpheusBattery-$VERSION.sparkle.txt

step "Fertig: $ZIP"

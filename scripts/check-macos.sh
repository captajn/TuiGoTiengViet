#!/bin/sh
# macOS (InputMethodKit) build check — mirrors check-ios.sh.
# Runs on macOS only: swift test + xcodegen + unsigned xcodebuild, then
# packages the .app bundle. Icons are generated from app/logo.jpg into
# macos/Resources/ before project generation so they get bundled.
set -eu
repo=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
PYTHONSAFEPATH=1 python3 "$repo/scripts/check-no-diagnostics.py"

# engine unit tests (shared Swift package)
cd "$repo/ios" && swift test

cd "$repo/macos"
command -v xcodebuild >/dev/null
if ! command -v xcodegen >/dev/null 2>&1 && [ ! -d TuiGoMac.xcodeproj ]; then
  echo "missing xcodegen and TuiGoMac.xcodeproj" >&2
  exit 1
fi

# icons from the shipped mascot (app/logo.jpg) — same source as mobile.
iconset=build/AppIcon.iconset
mkdir -p "$iconset" build
sips -s format tiff -Z 32 "$repo/app/logo.jpg" --out Resources/icon.tiff >/dev/null
for px in 16 32 128 256 512; do
  sips -s format png -Z $px "$repo/app/logo.jpg" --out "$iconset/icon_${px}x${px}.png" >/dev/null
  dbl=$((px*2))
  sips -s format png -Z $dbl "$repo/app/logo.jpg" --out "$iconset/icon_${px}x${px}@2x.png" >/dev/null
done
iconutil -c icns "$iconset" -o Resources/AppIcon.icns

if command -v xcodegen >/dev/null 2>&1; then
  xcodegen
fi
set -- -project TuiGoMac.xcodeproj -scheme TuiGoMac -configuration Release -derivedDataPath "$repo/build/macos"
if [ -n "${TUIGO_VERSION:-}" ]; then
  set -- "$@" "MARKETING_VERSION=$TUIGO_VERSION"
fi
if [ "${TUIGO_UNIVERSAL:-0}" = "1" ]; then
  set -- "$@" "ARCHS=arm64 x86_64" ONLY_ACTIVE_ARCH=NO
fi
xcodebuild "$@" build CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO

appdir="$repo/build/macos/Build/Products/Release/Tui Go.app"
test -d "$appdir"
if [ "${TUIGO_UNIVERSAL:-0}" = "1" ]; then
  archs=$(lipo -info "$appdir/Contents/MacOS/Tui Go")
  echo "$archs" | grep -q 'arm64'
  echo "$archs" | grep -q 'x86_64'
fi
codesign --force --deep --sign - "$appdir"
codesign --verify --deep --strict "$appdir"
test -f "$appdir/Contents/Resources/icon.tiff"
test -f "$appdir/Contents/Resources/AppIcon.icns"
# Info.plist contract HIToolbox depends on: the bundle id must carry the
# ".inputmethod." component and the mode list uses the *Key suffix names,
# otherwise the input source never shows up in the input menu.
plist="$appdir/Contents/Info.plist"
plutil -lint "$plist" >/dev/null
plutil -extract CFBundleIdentifier raw "$plist" | grep -q '\.inputmethod\.'
plutil -extract CFBundleIdentifier raw "$plist" | grep -q 'com.tuigo.inputmethod.TuiGo'
plutil -extract ComponentInputModeDict.tsInputModeListKey xml1 -o - "$plist" \
  | grep -q 'com.tuigo.inputmethod.TuiGo.vi'
plutil -extract ComponentInputModeDict.tsVisibleInputModeOrderedArrayKey xml1 -o - "$plist" \
  | grep -q 'com.tuigo.inputmethod.TuiGo.vi'
test -f "$appdir/Contents/Resources/vi.lproj/InfoPlist.strings"
test -f "$appdir/Contents/Resources/en.lproj/InfoPlist.strings"
echo "check-macos: PASS -> $appdir"

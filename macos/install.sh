#!/bin/sh
# Build (if needed) and install Tui Go (InputMethodKit) for the current macOS user.
#
#   ./install.sh            build & install into ~/Library/Input Methods/
#   ./install.sh --no-build install an already-built build/macos/.../Tui Go.app
set -eu

HERE=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
REPO=$(CDPATH='' cd -- "$HERE/.." && pwd)
APP_SRC="$REPO/build/macos/Build/Products/Release/Tui Go.app"
DEST_DIR="$HOME/Library/Input Methods"
DEST_APP="$DEST_DIR/Tui Go.app"

if [ "${1:-}" != "--no-build" ]; then
	sh "$REPO/scripts/check-macos.sh"
fi

test -d "$APP_SRC" || { echo "missing $APP_SRC — run sh scripts/check-macos.sh first" >&2; exit 1; }

echo "==> ad-hoc signing $APP_SRC"
codesign --force --deep --sign - "$APP_SRC"
codesign --verify --deep --strict "$APP_SRC"

echo "==> installing to $DEST_APP"
mkdir -p "$DEST_DIR"
rm -rf "$DEST_APP"
cp -R "$APP_SRC" "$DEST_APP"

LSREG="/System/Library/Frameworks/CoreServices.framework/Versions/Current/Frameworks/LaunchServices.framework/Versions/Current/Support/lsregister"
if [ -x "$LSREG" ]; then
	"$LSREG" -f -R "$DEST_APP" >/dev/null 2>&1 || true
fi

if command -v swift >/dev/null 2>&1; then
	swift -e "import Carbon; import Foundation; _ = TISRegisterInputSource(URL(fileURLWithPath: \"$DEST_APP\") as CFURL)" >/dev/null 2>&1 || true
fi

echo "==> installed to $DEST_APP"
echo "Add 'Tui Gõ' in System Settings -> Keyboard -> Input Sources -> Edit -> (+) -> Vietnamese."
echo "If 'Tui Gõ' does not appear immediately, log out and log back in once."
echo "Config dir: $HOME/Library/Application Support/TuiGo/ (tuigo.ini, macro.txt, keymap.txt)"

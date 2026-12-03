#!/bin/sh
# Package an already-built macOS Tui Go.app into .dmg and .zip release artifacts.
# Usage: sh scripts/package-macos.sh <version> [output_dir]
set -eu

VERSION="${1:-}"
OUT_DIR="${2:-dist}"
if [ -z "$VERSION" ]; then
  echo "usage: sh scripts/package-macos.sh <version> [output_dir]" >&2
  exit 1
fi
VERSION="${VERSION#macos-}"
VERSION="${VERSION#v}"

REPO=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
APP_SRC="$REPO/build/macos/Build/Products/Release/Tui Go.app"
test -d "$APP_SRC" || { echo "missing $APP_SRC — run TUIGO_UNIVERSAL=1 sh scripts/check-macos.sh first" >&2; exit 1; }

mkdir -p "$OUT_DIR"
OUT_ABS=$(CDPATH='' cd -- "$OUT_DIR" && pwd)

STAGE="$REPO/build/macos-package"
rm -rf "$STAGE"
mkdir -p "$STAGE/Tui Go"

# Preserve app bundle structure and ad-hoc signature.
ditto "$APP_SRC" "$STAGE/Tui Go/Tui Go.app"
codesign --force --deep --sign - "$STAGE/Tui Go/Tui Go.app"
codesign --verify --deep --strict "$STAGE/Tui Go/Tui Go.app"

cat > "$STAGE/Tui Go/Install Tui Go.command" <<'EOF'
#!/bin/sh
set -eu

HERE=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
APP_SRC="$HERE/Tui Go.app"
DEST_DIR="$HOME/Library/Input Methods"
DEST_APP="$DEST_DIR/Tui Go.app"

if [ ! -d "$APP_SRC" ]; then
  echo "Không tìm thấy 'Tui Go.app' cạnh script này." >&2
  exit 1
fi

echo "==> Đang cài Tui Gõ vào $DEST_APP ..."
mkdir -p "$DEST_DIR"
rm -rf "$DEST_APP"
ditto "$APP_SRC" "$DEST_APP"

# Clear Gatekeeper quarantine from GitHub download and ensure valid ad-hoc signature.
xattr -dr com.apple.quarantine "$DEST_APP" >/dev/null 2>&1 || true
codesign --force --deep --sign - "$DEST_APP"
codesign --verify --deep --strict "$DEST_APP"

LSREG="/System/Library/Frameworks/CoreServices.framework/Versions/Current/Frameworks/LaunchServices.framework/Versions/Current/Support/lsregister"
if [ -x "$LSREG" ]; then
  "$LSREG" -f -R "$DEST_APP" >/dev/null 2>&1 || true
fi

if command -v swift >/dev/null 2>&1; then
  swift -e "import Carbon; import Foundation; _ = TISRegisterInputSource(URL(fileURLWithPath: \"$DEST_APP\") as CFURL)" >/dev/null 2>&1 || true
fi

echo ""
echo "==> Đã cài đặt thành công vào: $DEST_APP"
echo "1. Mở System Settings -> Keyboard -> Input Sources -> Edit -> (+) -> Vietnamese -> chọn 'Tui Gõ'."
echo "2. Nếu chưa thấy 'Tui Gõ' xuất hiện ngay, hãy Log Out rồi đăng nhập lại một lần."
echo "3. Thư mục cấu hình: $HOME/Library/Application Support/TuiGo/"
EOF
chmod +x "$STAGE/Tui Go/Install Tui Go.command"

cat > "$STAGE/Tui Go/HUONG_DAN_CAI_DAT.txt" <<EOF
Tui Gõ v${VERSION} cho macOS (Universal: Apple Silicon + Intel, macOS 12+)
=========================================================================

CÁCH CÀI ĐẶT NHANH:
1. Mở file .dmg (hoặc giải nén .zip).
2. Nhấp chuột phải vào "Install Tui Go.command" -> chọn Open (Mở) -> chọn Open nếu macOS hỏi xác nhận.
   (Hoặc mở Terminal tại thư mục này và chạy: ./Install\ Tui\ Go.command)
3. Vào System Settings -> Keyboard -> Input Sources -> Edit -> (+) -> Vietnamese -> thêm "Tui Gõ".
4. Nếu chưa thấy "Tui Gõ" hiện ra ngay, hãy đăng xuất (Log Out) rồi đăng nhập lại một lần.

LƯU Ý:
- App được ký ad-hoc (không qua Apple Developer notarization), nên script cài đặt sẽ tự gỡ cờ quarantine sau khi copy vào ~/Library/Input Methods/Tui Go.app.
- Cấu hình lưu tại: ~/Library/Application Support/TuiGo/ (tuigo.ini, macro.txt, keymap.txt).
EOF

ZIP_PATH="$OUT_ABS/tuigo-v${VERSION}-macos-universal.zip"
DMG_PATH="$OUT_ABS/tuigo-v${VERSION}-macos-universal.dmg"
rm -f "$ZIP_PATH" "$DMG_PATH"

ditto -c -k --sequesterRsrc --keepParent "$STAGE/Tui Go" "$ZIP_PATH"
hdiutil create -volname "Tui Go v${VERSION}" -srcfolder "$STAGE/Tui Go" -ov -format UDZO "$DMG_PATH" >/dev/null

test -s "$ZIP_PATH"
test -s "$DMG_PATH"
rm -rf "$STAGE"

echo "package-macos: PASS"
ls -lh "$ZIP_PATH" "$DMG_PATH"

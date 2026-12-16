# Tui Gõ (TuiGo)

<p align="center">
  <em>Offline Vietnamese input method for Windows, macOS, Linux, Android and iOS.<br>
  On-device processing · no typing history · no telemetry.</em>
</p>

<p align="center">
  <a href="README.md">Tiếng Việt</a> ·
  <a href="#download">Download</a> ·
  <a href="#platforms">Platforms</a> ·
  <a href="#privacy">Privacy</a> ·
  <a href="#build">Build</a> ·
  <a href="ROADMAP.md">Roadmap</a>
</p>

## What it is

**Tui Gõ** turns Vietnamese Telex / VNI / VIQR keystrokes into Vietnamese text entirely on
the device. One engine, ported from UniKey's `ukengine` to **Go, Kotlin and Swift**, with a
native input layer per platform: a Win32 hook app on Windows, InputMethodService on Android,
a Keyboard Extension on iOS, InputMethodKit on macOS, and IBus plus a fcitx5 addon on Linux.

No account, no server, no typing history. Each platform stores its settings as local text
files next to the app or in the platform's private app storage.

~~~text
Telex   tieengs        →  tiếng
        xin chaof      →  xin chào
        nguwowif       →  người
VNI     vie6t5 nam     →  việt nam
~~~

These pairs are asserted by the engine test suite (`app/engine/engine_test.go`).

## Download

Installers and portable builds are attached to the
[Releases page](https://github.com/captajn/TuiGoTiengViet/releases). Release history:
[CHANGELOG.md](CHANGELOG.md).

| Platform | Files | Notes |
| --- | --- | --- |
| Windows | `tuigo.exe`, `tuigo-x64.zip`, `tuigo-arm64.zip` | Portable, nothing to install |
| Android | `tuigo-vX.Y.Z.apk` | Android 8.0+; release APKs are signed with the project key |
| iOS / iPadOS | `tuigo-vX.Y.Z.ipa` | Unsigned IPA — sign/provision before installing |
| macOS | `tuigo-vX.Y.Z-macos-universal.dmg` | macOS 12+ (Universal); ad-hoc signed, **not notarized** |
| Linux | `fcitx5-tuigo_*.deb`, `fcitx5-tuigo-*.rpm`, or `linux/install.sh` | IBus engine or fcitx5 addon |

Not every release ships every file. Each release body states which artifacts are signed and
which have not been verified on real hardware.

## Platforms

| Platform | Component | Build requirements |
| --- | --- | --- |
| Windows | Portable app, tray icon, HUD, settings UI | Windows x64 / ARM64; Go 1.23+ |
| Android | Settings app + InputMethodService | Android 8.0+; JDK 17, Android SDK |
| iOS / iPadOS | Settings app + Keyboard Extension | iOS 15+; macOS, Xcode, XcodeGen |
| macOS | InputMethodKit + SwiftUI settings | macOS 12+; Xcode, XcodeGen |
| Linux | IBus engine or fcitx5 addon + Fyne settings | IBus or fcitx5; Go 1.23+, GL/X11 libs for the GUI |

The repository contains sources for all five platforms. Build success or a shipped source
tree does not by itself prove the keyboard renders and behaves correctly on every device —
see [Verify](#verify).

## Features

- **Telex, VNI, VIQR**; free tone placement, old/new tone style, spell check, foreign-word restore.
- **Macros (gõ tắt)** stored locally; Backspace undoes through the engine.
- **Windows:** simple Telex, Telex + VNI, MS-VI and custom keymaps; Unicode/TCVN3;
  SendInput or clipboard output; per-app exclusion list; hotkeys; tray icon; HUD;
  six light/dark UI themes, including a **GTA VI** theme (Vice City purple with a
  pink–orange–cyan gradient taken from the official logo).
- **Android/iOS:** three input methods, themes, number row, quick-paste suggestion from
  clipboard, key size/spacing controls, macro manager. Swipe the Space bar to move the
  cursor; hold it for the language / input-method / keyboard menu.
- **macOS/Linux:** pick the input method in settings, toggle Vietnamese from the input menu
  or a hotkey. The word being composed stays in marked text/preedit until a word boundary.
  Linux also ships a **fcitx5** addon (`fcitx5/`, "Sen" mode: characters are committed as
  you type, no preedit, tone fixes delete and re-commit).

### Windows: per-app language memory and exclusions

**Settings → Appearance & System → Excluded apps** lets you remember VI/EN per `.exe` name.
The option is off by default and stores only the on/off state, not typed content.

`exclude.txt` next to the executable accepts lines such as:

~~~text
notepad.exe
game.exe|lock
metro.exe|clip
acad.exe|tcvn,vni
~~~

Flags: `lock`, `clip`, `safedel`, `tcvn`, and an input method (`telex`, `stelex`, `vni`,
`viqr`, `msvi`, `tvni`). Alt+Z or Ctrl+Shift toggles VI/EN; F5 opens settings, F9 toggles
macros, F12 resets the buffer. When a Windows machine drives a VM or remote session
(VMware, RustDesk, VNC, Parsec, `mstsc.exe`…) that also runs a Vietnamese IME, add the
remote/VM app to `exclude.txt` (for example `vmware.exe|lock`) to avoid Backspace conflicts
between two IMEs.

## Privacy

### Typing content and diagnostics

- The app transforms the word being composed in memory. It does not store typing history and
  does not send typed content to a server.
- The current source has no diagnostic log files, heartbeat, correction statistics or app-exit
  tracking, and no debug-log switch.
- No analytics, telemetry or crash-upload SDK is linked into product source.
- Older Windows builds may still write `crash.log`. Only a binary built from current source
  carries this behaviour, and the app does not delete your old log files.
- Crash reports produced by the OS, runtime or framework belong to the platform; this is not a
  promise that every OS log is disabled.

### What is stored

| Platform | Location | Data |
| --- | --- | --- |
| Windows | Next to `tuigo.exe` | `tuigo.ini`, `macro.txt`, `keymap.txt`, `exclude.txt`; `version.txt` and `update-stamp.txt` hold version/update state |
| Android | Private app storage | SharedPreferences, `macro.txt`, theme/input-method choices, VI/EN per app package; with **clipboard history** enabled: `clipboard_history.json` + `clips/` |
| iOS / iPadOS | App Group `group.com.tuigo` + extension preferences | Options, `macro.txt`; VI/EN per document identifier where the extension can write; with **clipboard history** enabled: `clipboard_history.json` + `clips/` (only with Full Access) |
| macOS | `~/Library/Application Support/TuiGo/` | `tuigo.ini`, `macro.txt`, `keymap.txt` |
| Linux | `$XDG_CONFIG_HOME/tuigo/`, default `~/.config/tuigo/` | `tuigo.ini`, `macro.txt`, `keymap.txt` |

Macros you enter are stored as local text, not typing history. The app does not encrypt these
files itself. Android sets `allowBackup=false`; OS-level backup on other platforms depends on
device configuration.

Windows creates a Run key or scheduled task only when you enable that option. macOS may
create a LaunchAgent when you choose launch-at-login.

### Permissions and clipboard

- **Windows:** a keyboard/mouse hook handles typing, cursor and hotkeys. Clipboard output and
  the selection-compat path may read/replace the clipboard temporarily to send or fix text,
  with a restore mechanism; that data is not logged or uploaded.
- **Android:** registers a keyboard service with `BIND_INPUT_METHOD`. With quick-paste
  suggestions on, the keyboard reads the in-memory clipboard entry to show a paste chip. With
  **clipboard history** on (default on), it records copied items while the keyboard runs
  (cap configurable, default 50), stored locally in private app storage, never synced; items
  marked sensitive and copies inside password fields are skipped. The manifest does not request
  `INTERNET`; you choose and enable the keyboard in system settings.
- **iOS:** the extension does not require Full Access to type. Writing VI/EN state to the App
  Group or reading the system pasteboard depends on the permission iOS grants; without it the
  toggle still works for the session. With Full Access, **clipboard history** keeps items
  copied while the keyboard is open (default 50, password fields skipped) in the App Group.
  Full Access is never used to connect to the network.
- **macOS/Linux:** use the OS input-method API. The typing path has no HTTP client or
  cloud-sync feature.

### Network and updates

Only **tuigo-updater.exe**, an optional Windows companion, contains an HTTP client. When it
sits next to the app, the app starts it; automatic checks are limited to roughly once every
20 hours. The **Check for updates** button triggers a manual check.

The updater queries this repository's GitHub Releases and downloads assets from URLs GitHub
returns; GitHub can see the request IP, time and User-Agent. It never sends macros,
configuration or typed content, and asks before replacing the running build.

Do not place the updater next to the app if you want that path gone. Android, iOS, macOS and
Linux have no built-in network updater. Build tooling may download dependencies; that is
separate from runtime keyboard behaviour.

## Build

Run from the repository root unless a command `cd`s elsewhere.

### Windows

Nothing to install: put `tuigo.exe` in a writable folder so settings/macros can be saved.

~~~powershell
cd app
go build -ldflags "-H windowsgui -s -w" -o ../tuigo.exe .
go build -ldflags "-H windowsgui -s -w" -o ../tuigo-updater.exe ./updater
~~~

The updater is optional. Keep the canonical binary at the repository root rather than
creating another `app/tuigo.exe`.

### Android

~~~powershell
cd android
./gradlew.bat :engine:test :app:assembleDebug
~~~

The debug APK is at `android/app/build/outputs/apk/debug/app-debug.apk`. Install it, then open
**Tui Gõ → Enable keyboard → Select keyboard**. Release builds (`:app:assembleRelease`) are
signed with certificate SHA-256
`4e5f43f62a3c5442ddb85663fa1fe812fc1d655620a70693659d0feb14b67f1b` (V2 + V3); a debug APK
cannot replace a differently signed release install.

### iOS / iPadOS

On macOS with Xcode and XcodeGen:

~~~sh
cd ios
xcodegen
open TuiGo.xcodeproj
~~~

Pick the TuiGo scheme; the simulator needs no signing for testing. Installing on a device
needs provisioning for both the app and the keyboard extension. Then add Tui Gõ in
**Settings → General → Keyboard → Keyboards → Add New Keyboard**.

### macOS

~~~sh
cd macos
./install.sh
~~~

Or build only, for verification: `sh scripts/check-macos.sh` (builds and ad-hoc signs at
`build/macos/Build/Products/Release/Tui Go.app`). `./install.sh` copies into
`~/Library/Input Methods/` and registers with the system; then add **Tui Gõ** in
**System Settings → Keyboard → Input Sources** (log out/in if macOS does not list it yet).

Toggle VI/EN and the input method (Telex, VNI, VIQR, Telex + VNI…) from the input menu or
Ctrl+Shift / Alt+Z. On a JIS keyboard the 英数 key switches to EN, かな to VI, and ¥ types `\`
(configurable). The composing text has no underline/background by default. Settings and the
macro editor live in the same app.

### Linux

Ubuntu/Debian needs IBus; building the GUI additionally needs GL/X11 development headers and
pkg-config. `scripts/check-linux.sh` lists the dependencies for build and tests.

~~~sh
cd linux
./install.sh
ibus restart
~~~

The default install is per-user into `~/.local/lib/tuigo/`; then add Tui Gõ to your input
sources. `./install.sh --system` installs system-wide (needs admin rights);
`./uninstall.sh` removes it.

## Verify

~~~powershell
python -P scripts/check-no-diagnostics.py
powershell -File scripts/check-diagnostics.ps1
powershell -File scripts/check-mobile.ps1
~~~

On the matching host:

~~~sh
sh scripts/check-ios.sh
sh scripts/check-macos.sh
sh scripts/check-linux.sh
~~~

The source guards inspect all five platforms for diagnostic/debug log paths, telemetry SDKs
and HTTP clients in the typing path, and check the Android manifest and iOS keyboard
permission requests.

Engine build/tests do not prove that a keyboard renders or interacts correctly on every
device: iOS/macOS need native verification on macOS, Linux needs a real IBus session, and
Android needs a suitable emulator or device for interaction tests.

## Project layout

~~~text
app/          Windows app + Go engine + optional updater
android/      Settings app, Android keyboard and Kotlin engine
ios/          iOS app, Keyboard Extension, Swift engine, shared preferences
macos/        InputMethodKit, settings and macro editor
linux/        IBus engine, Fyne settings and install/uninstall scripts
scripts/      Checks, metadata and packaging
assets/       Logo and reference images
~~~

## License and attribution

Released under the **GNU General Public License v3.0 or later** (`GPL-3.0-or-later`) — see
[LICENSE](LICENSE).

The engine is a port to Go, Kotlin and Swift of **UniKey `ukengine`**, Copyright (C) 2000–2005
Pham Kim Long, released under the GNU Lesser General Public License v2.0 or later
(`LGPL-2.0-or-later`). The data tables in `app/engine/tables.go`,
`android/engine/.../Tables.kt` and `ios/Sources/TuiGoEngine/Tables.swift` are ported from
`ukengine.cpp`, `inputproc.cpp` and the `vnconv` data; the matching logic lives in `lexi.go`,
`Lexi.kt` and `Lexi.swift`.

LGPL-2.0-or-later permits choosing a newer LGPL version, and LGPL-3.0 is compatible with
GPL-3.0 — so the engine part is redistributed here as `GPL-3.0-or-later`, matching the rest
of the repository.

The `fcitx5/` addon is `GPL-3.0-or-later`; Sen mode is inspired by **Gõ Sen** by Ngó Sen;
the logo and images in `assets/` are supplied by the project author.

Contributions via pull request are accepted under the same license; see
[CONTRIBUTING.md](CONTRIBUTING.md) and [SECURITY.md](SECURITY.md).

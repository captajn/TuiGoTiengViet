import Cocoa
import InputMethodKit
import TuiGoEngine

// One InputController per client context (per text field). Mirrors the
// Windows hook logic: printable chars feed the engine, navigation and
// modifier chords reset it, Ctrl+Shift / Alt+Z toggle Vietnamese.
@objc(TuiGoInputController)
final class InputController: IMKInputController {

    private var session: Session!
    private var cfg = TuiGoConfig.load()
    private var hasMarkedText = false
    private var configObserver: NSObjectProtocol?

    // Ctrl+Shift clean-chord state (fires on release, like Windows). Purity is
    // a timestamp of the last non-chord key rather than a latch: a latch that
    // one interrupted chord left dirty kept swallowing the next Ctrl+Shift.
    private var ctrlHeld = false
    private var shiftHeld = false
    private var chordArmed = false
    private var chordDirtyAt = Date.distantPast
    private var noneHeldAt = Date.distantPast
    private var firstReleaseAt = Date.distantPast

    override init(server: IMKServer!, delegate: Any!, client inputClient: Any!) {
        super.init(server: server, delegate: delegate, client: inputClient)
        reloadConfig()
        configObserver = NotificationCenter.default.addObserver(
            forName: .tuiGoConfigDidChange, object: nil, queue: .main
        ) { [weak self] _ in
            self?.reloadConfig()
        }
    }

    deinit {
        if let obs = configObserver {
            NotificationCenter.default.removeObserver(obs)
        }
    }

    private func reloadConfig() {
        cfg = TuiGoConfig.load()
        if session == nil {
            session = Session(viet: cfg.vietKey)
        } else {
            apply(session.setViet(cfg.vietKey))
        }
        session.autoCap = cfg.autoCap
        session.eng.setOptions(cfg.engineOptions())
        session.eng.setInputMethod(cfg.inputMethod)
        _ = session.eng.loadMacroFile(TuiGoConfig.macroURL.path)
        _ = session.eng.loadKeyMapFile(TuiGoConfig.keymapURL.path)
    }

    override func activateServer(_ sender: Any!) {
        super.activateServer(sender)
        reloadConfig() // pick up settings/macro edits
    }

    override func deactivateServer(_ sender: Any!) {
        apply(session.reset())
        super.deactivateServer(sender)
    }

    override func commitComposition(_ sender: Any!) {
        apply(session.reset())
    }

    override func recognizedEvents(_ sender: Any!) -> Int {
        return Int(NSEvent.EventTypeMask([.keyDown, .flagsChanged]).rawValue)
    }

    // MARK: key handling

    private static let resetKeyCodes: Set<UInt16> = [
        36, 76,          // Return, KP_Enter
        48,              // Tab
        53,              // Escape
        123, 124, 125, 126, // arrows
        115, 119, 116, 121, // Home, End, PageUp, PageDown
        117, 114,        // forward Delete, Insert/Help
        122, 120, 99, 118, 96, 97, 98, 100, 101, 109, 103, 111, // F1..F12
    ]

    override func handle(_ event: NSEvent!, client sender: Any!) -> Bool {
        guard let event = event else { return false }
        if event.type == .flagsChanged {
            handleFlags(event)
            return false
        }
        guard event.type == .keyDown else { return false }

        let mods = event.modifierFlags
            .intersection(.deviceIndependentFlagsMask)

        // hotkeys — checked before the shortcut gate
        if cfg.toggles.contains("alt+z") && mods.contains(.option)
            && !mods.contains(.control) && !mods.contains(.command)
            && event.charactersIgnoringModifiers?.lowercased() == "z" {
            toggleViet()
            return true
        }

        // JIS keyboards: 英数 (Eisu) forces English and かな (Kana) forces
        // Vietnamese — the pair Japanese IMEs bind on those two keys, which sit
        // either side of Space on every JIS laptop. Handled before the shortcut
        // gate so it also stays clear of the Ctrl+Shift chord state.
        if event.keyCode == 102 { // kVK_JIS_Eisu
            setViet(false)
            return true
        }
        if event.keyCode == 104 { // kVK_JIS_Kana
            setViet(true)
            return true
        }
        // JIS keyboards: the ¥ key (keyCode 93) sits where ANSI has backslash.
        // Insert "\" directly and consume the event so it works in both VI and EN
        // modes (session.feed(0x5C) would forward "\" as a word-break, letting the
        // client receive the original "¥" event instead).
        if event.keyCode == 93, cfg.jisYenBackslash,
           !mods.contains(.control), !mods.contains(.option), !mods.contains(.command),
           event.characters == "¥" {
            let act = session.feed(0x5C)
            if !act.forward {
                return apply(act)
            }
            apply(act)
            self.client()?.insertText("\\", replacementRange: NSRange(location: NSNotFound, length: 0))
            return true
        }

        // any non-modifier key dirties a pending chord
        if ctrlHeld || shiftHeld {
            chordDirtyAt = Date()
        }

        // Ctrl/Option/Command shortcuts bypass the engine, word invalidated.
        if mods.contains(.control) || mods.contains(.option) || mods.contains(.command) {
            apply(session.reset())
            return false
        }

        if Self.resetKeyCodes.contains(event.keyCode) {
            if event.keyCode == 36 || event.keyCode == 76 {
                apply(session.enterPressed())
            } else {
                apply(session.reset())
            }
            return false
        }

        if event.keyCode == 51 { // Backspace
            return apply(session.backspace())
        }

        session.eng.shiftPressed = mods.contains(.shift)
        session.eng.capsLockOn = mods.contains(.capsLock)

        guard let chars = event.characters, !chars.isEmpty else {
            return false // dead-key step etc: pass through, keep word
        }
        // feed each produced codepoint (normally one)
        var consumed = true
        for scalar in chars.unicodeScalars {
            if !apply(session.feed(scalar.value)) {
                consumed = false
            }
        }
        return consumed
    }

    private func handleFlags(_ event: NSEvent) {
        guard cfg.toggles.contains("ctrl+shift") else {
            ctrlHeld = false
            shiftHeld = false
            chordArmed = false
            return
        }
        let m = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        let ctrl = m.contains(.control), shift = m.contains(.shift)
        if m.contains(.option) || m.contains(.command) {
            chordDirtyAt = Date()
            chordArmed = false
        }
        if !ctrlHeld && !shiftHeld {
            noneHeldAt = Date()
        }
        if ctrl && shift && !(ctrlHeld && shiftHeld)
            && chordDirtyAt < noneHeldAt
            && Date().timeIntervalSince(noneHeldAt) < 0.8 {
            chordArmed = true
        }
        if chordArmed && !ctrl && !shift {
            chordArmed = false
            if chordDirtyAt < noneHeldAt && ((ctrlHeld && shiftHeld)
                || Date().timeIntervalSince(firstReleaseAt) < 0.7) {
                toggleViet()
            }
        } else if chordArmed && !(ctrl && shift) {
            firstReleaseAt = Date()
        }
        ctrlHeld = ctrl
        shiftHeld = shift
    }

    private func toggleViet() {
        setViet(!cfg.vietKey)
    }

    private func setViet(_ on: Bool) {
        guard cfg.vietKey != on else { return }
        cfg.vietKey = on
        apply(session.setViet(on))
        try? cfg.save()
    }

    // MARK: applying session actions to the client

    // Always pass an NSAttributedString with transparent sRGB background so
    // NSTextView does not apply markedTextAttributes (yellow/dark block fill).
    // For "no underline", use single style + near-zero non-zero sRGB alpha so
    // Chromium/Blink does not treat underlineStyle==0 or alpha==0 as a sentinel
    // for its thick default foreground underline.
    private static let preeditPlainAttrs: [NSAttributedString.Key: Any] = [
        .underlineStyle: NSUnderlineStyle.single.rawValue,
        .underlineColor: NSColor(srgbRed: 0.5, green: 0.5, blue: 0.5, alpha: 0.01),
        .backgroundColor: NSColor(srgbRed: 0, green: 0, blue: 0, alpha: 0),
    ]
    private static let preeditUnderlinedAttrs: [NSAttributedString.Key: Any] = [
        .underlineStyle: NSUnderlineStyle.single.rawValue,
        .underlineColor: NSColor(srgbRed: 0.5, green: 0.5, blue: 0.5, alpha: 0.6),
        .backgroundColor: NSColor(srgbRed: 0, green: 0, blue: 0, alpha: 0),
    ]

    @discardableResult
    private func apply(_ a: Session.Action) -> Bool {
        let client = self.client()
        let notFound = NSRange(location: NSNotFound, length: 0)
        if !a.commit.isEmpty {
            client?.insertText(Self.u16(a.commit), replacementRange: notFound)
            hasMarkedText = false
        } else if a.preedit.isEmpty && hasMarkedText {
            client?.setMarkedText("", selectionRange: NSRange(location: 0, length: 0),
                                  replacementRange: notFound)
            hasMarkedText = false
        }
        if !a.preedit.isEmpty {
            let str = Self.u16(a.preedit)
            let attrs = cfg.preeditNoUnderline ? Self.preeditPlainAttrs : Self.preeditUnderlinedAttrs
            let attr = NSAttributedString(string: str, attributes: attrs)
            client?.setMarkedText(attr,
                selectionRange: NSRange(location: str.utf16.count, length: 0),
                replacementRange: notFound)
            hasMarkedText = true
        }
        return !a.forward
    }

    private static func u16(_ units: [UInt16]) -> String {
        return String(utf16CodeUnits: units, count: units.count)
    }

    // MARK: input menu

    override func menu() -> NSMenu! {
        let menu = NSMenu()
        let vietItem = NSMenuItem(
            title: "Tiếng Việt", action: #selector(toggleFromMenu(_:)),
            keyEquivalent: "")
        vietItem.target = self
        vietItem.state = session.viet ? .on : .off
        menu.addItem(vietItem)

        menu.addItem(.separator())
        for (label, im, action) in Self.inputMethods {
            let item = NSMenuItem(title: label, action: action, keyEquivalent: "")
            item.target = self
            item.state = cfg.inputMethod == im ? .on : .off
            menu.addItem(item)
        }

        menu.addItem(.separator())
        let settings = NSMenuItem(
            title: "Cài đặt Tui Gõ…",
            action: #selector(openSettingsFromMenu(_:)), keyEquivalent: "")
        settings.target = self
        menu.addItem(settings)
        return menu
    }

    private static let inputMethods: [(String, Int, Selector)] = [
        ("Telex", 0, #selector(selectIMTelex(_:))),
        ("VNI", 1, #selector(selectIMVNI(_:))),
        ("VIQR", 2, #selector(selectIMVIQR(_:))),
        ("MS Vi (AllCode)", 3, #selector(selectIMMSVi(_:))),
        ("Telex đơn giản", 5, #selector(selectIMTelexSimple(_:))),
        ("Telex + VNI", 6, #selector(selectIMTelexVNI(_:))),
    ]

    private func selectIM(_ im: Int) {
        apply(session.reset())
        cfg.inputMethod = im
        session.eng.setInputMethod(im)
        try? cfg.save()
    }

    @objc func toggleFromMenu(_ sender: Any?) { toggleViet() }
    @objc func selectIMTelex(_ sender: Any?) { selectIM(0) }
    @objc func selectIMVNI(_ sender: Any?) { selectIM(1) }
    @objc func selectIMVIQR(_ sender: Any?) { selectIM(2) }
    @objc func selectIMMSVi(_ sender: Any?) { selectIM(3) }
    @objc func selectIMTelexSimple(_ sender: Any?) { selectIM(5) }
    @objc func selectIMTelexVNI(_ sender: Any?) { selectIM(6) }

    @objc func openSettingsFromMenu(_ sender: Any?) {
        AppDelegate.showSettings()
    }
}

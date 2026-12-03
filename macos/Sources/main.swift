import Cocoa
import InputMethodKit
import SwiftUI

// Tui Go input method for macOS — InputMethodKit server + settings window
// in one process. The OS launches this bundle from ~/Library/Input Methods.

let kConnectionName = "TuiGo_Connection"

final class AppDelegate: NSObject, NSApplicationDelegate {
    static private(set) var shared: AppDelegate?
    private var settingsWindow: NSWindow?
    // Retain the server for the lifetime of the process; `_ = IMKServer(...)`
    // lets ARC release it immediately before NSApplication.run().
    private var server: IMKServer?

    override init() {
        super.init()
        AppDelegate.shared = self
    }

    // IMKServer(name:bundleIdentifier:) reads InputMethodServerControllerClass
    // from Info.plist. The older name:controllerClass:delegateClass: variant
    // dereferences an unallocated _private (0x8) in _IMKServerLegacy on macOS 14/15.
    func startServer(connectionName: String, bundleIdentifier: String) {
        server = IMKServer(name: connectionName, bundleIdentifier: bundleIdentifier)
    }

    static func showSettings() {
        shared?.showSettingsWindow()
    }

    private func showSettingsWindow() {
        if settingsWindow == nil {
            let view = SettingsView()
            let hosting = NSHostingController(rootView: view)
            let win = NSWindow(contentViewController: hosting)
            win.title = "Cài đặt Tui Gõ"
            win.styleMask = [.titled, .closable, .miniaturizable, .resizable]
            win.setContentSize(NSSize(width: 680, height: 560))
            win.minSize = NSSize(width: 620, height: 480)
            win.center()
            win.isReleasedWhenClosed = false
            settingsWindow = win
        }
        NSApp.setActivationPolicy(.accessory)
        NSApp.activate(ignoringOtherApps: true)
        settingsWindow?.makeKeyAndOrderFront(nil)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false // the IMK server must keep running
    }
}

let delegate = AppDelegate()
NSApplication.shared.delegate = delegate
if let bundleIdentifier = Bundle.main.bundleIdentifier {
    delegate.startServer(connectionName: kConnectionName, bundleIdentifier: bundleIdentifier)
}
NSApplication.shared.run()

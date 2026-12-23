import AppKit
import LatchCore
import SwiftUI

/// The settings window. Closing it ends the session that Touch ID opened.
@MainActor
final class SettingsWindow: NSObject, NSWindowDelegate {
    private let coordinator: Coordinator
    private var window: NSWindow?

    init(coordinator: Coordinator) {
        self.coordinator = coordinator
    }

    var isOpen: Bool { window != nil }

    func open() {
        if window == nil {
            let view = SettingsView(model: SettingsModel(coordinator: coordinator))
            let new = NSWindow(contentViewController: NSHostingController(rootView: view))
            new.title = "Latch Settings"
            new.styleMask = [.titled, .closable, .resizable]
            new.isReleasedWhenClosed = false
            new.delegate = self
            new.center()
            window = new
        }
        NSApp.activate()
        window?.makeKeyAndOrderFront(nil)
    }

    /// Settings must not stay open for whoever comes next.
    func close() { window?.close() }

    func windowWillClose(_ notification: Notification) {
        window = nil
        coordinator.settings.hasCompletedFirstRun = true
        // Start at login may just have been turned on: launchd's copy takes over from this one.
        if coordinator.settings.startAtLogin, !KeepAlive.isAgentCopy, Bundle.main.bundleIdentifier != nil {
            Task { if await KeepAlive.handOver() { NSApp.terminate(nil) } }
        }
    }
}

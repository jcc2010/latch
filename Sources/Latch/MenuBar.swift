import AppKit

@MainActor
final class MenuBar: NSObject {
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let coordinator: Coordinator
    private let settingsWindow: SettingsWindow

    init(coordinator: Coordinator, settingsWindow: SettingsWindow) {
        self.coordinator = coordinator
        self.settingsWindow = settingsWindow
        super.init()
        item.button?.image = NSImage(systemSymbolName: "lock.fill", accessibilityDescription: "Latch")
        let menu = NSMenu()
        add("Lock All Now", #selector(lockAll), to: menu)
        menu.addItem(.separator())
        add("Settings…", #selector(openSettings), to: menu)
        add("Quit Latch", #selector(quit), to: menu)
        item.menu = menu
    }

    private func add(_ title: String, _ action: Selector, to menu: NSMenu) {
        menu.addItem(withTitle: title, action: action, keyEquivalent: "").target = self
    }

    @objc private func lockAll() { coordinator.lockAll() }

    @objc private func openSettings() {
        if settingsWindow.isOpen { return settingsWindow.open() }
        coordinator.authenticator.prompt(reason: "open Latch settings") { [settingsWindow] success in
            if success { settingsWindow.open() }
        }
    }

    @objc private func quit() {
        coordinator.authenticator.prompt(reason: "quit Latch") { [coordinator] success in
            guard success else { return }
            coordinator.send(.quitting)
            KeepAlive.turnOff()
            NSApp.terminate(nil)
        }
    }
}

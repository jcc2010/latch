import AppKit
import LatchCore

let app = NSApplication.shared
app.setActivationPolicy(.accessory)

let isBundled = Bundle.main.bundleIdentifier != nil
// Run from .build there is no bundle, so name the same preferences by hand.
let settings = LatchSettings(defaults: isBundled ? .standard : UserDefaults(suiteName: "com.wyome.latch")!)

let isHandOpened = isBundled && !KeepAlive.isAgentCopy
if isHandOpened, KeepAlive.anotherCopyIsRunning { exit(0) }
if KeepAlive.isAgentCopy, !settings.startAtLogin {
    // Start at login was turned off; macOS ends this copy as part of removing the agent.
    KeepAlive.turnOff()
    exit(0)
}

let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
let coordinator = Coordinator(settings: settings,
                              record: FrozenRecord(fileURL: support.appendingPathComponent("Latch/frozen.json")))
let settingsWindow = SettingsWindow(coordinator: coordinator)
coordinator.onLock = { settingsWindow.close() }
let menuBar = MenuBar(coordinator: coordinator, settingsWindow: settingsWindow)

Task { @MainActor in
    if isHandOpened, settings.startAtLogin, await KeepAlive.handOver() { exit(0) }
    coordinator.start()
    if !settings.hasCompletedFirstRun { settingsWindow.open() }
}
app.run()

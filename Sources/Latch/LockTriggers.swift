import AppKit
import LatchCore

/// Calls `onLock` when the screen locks or sleeps, the screen saver starts, the user session is
/// switched away, or there has been no input for the chosen time.
@MainActor
final class LockTriggers {
    private var gate = IdleGate()
    private let settings: LatchSettings
    private let onLock: @MainActor () -> Void

    init(settings: LatchSettings, onLock: @escaping @MainActor () -> Void) {
        self.settings = settings
        self.onLock = onLock

        let workspace = NSWorkspace.shared.notificationCenter
        let distributed = DistributedNotificationCenter.default()
        let sources: [(NotificationCenter, Notification.Name)] = [
            (workspace, NSWorkspace.willSleepNotification),
            (workspace, NSWorkspace.screensDidSleepNotification),
            (workspace, NSWorkspace.sessionDidResignActiveNotification),
            (distributed, Notification.Name("com.apple.screenIsLocked")),
            (distributed, Notification.Name("com.apple.screensaver.didstart")),
        ]
        for (center, name) in sources {
            center.addObserver(forName: name, object: nil, queue: .main) { _ in
                MainActor.assumeIsolated { onLock() }
            }
        }
        let timer = Timer(timeInterval: 15, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.checkIdle() }
        }
        RunLoop.main.add(timer, forMode: .common)
    }

    private func checkIdle() {
        let anyInput = CGEventType(rawValue: ~0)!
        let idle = CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: anyInput)
        if gate.shouldFire(idleSeconds: idle, thresholdMinutes: settings.idleMinutes) { onLock() }
    }
}

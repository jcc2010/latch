import AppKit
import LatchCore

/// Turns workspace notices about other apps into lock events.
@MainActor
final class AppWatcher {
    init(onEvent: @escaping @MainActor (LockEvent) -> Void) {
        func observe(_ name: Notification.Name, _ event: @escaping @Sendable (AppRef) -> LockEvent) {
            NSWorkspace.shared.notificationCenter.addObserver(forName: name, object: nil, queue: .main) { note in
                guard let running = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
                      let app = ProcessControl.ref(running) else { return }
                MainActor.assumeIsolated { onEvent(event(app)) }
            }
        }
        observe(NSWorkspace.willLaunchApplicationNotification) { .willLaunch($0) }
        observe(NSWorkspace.didActivateApplicationNotification, Self.surfaced)
        observe(NSWorkspace.didUnhideApplicationNotification, Self.surfaced)
        observe(NSWorkspace.didTerminateApplicationNotification) { .terminated(pid: $0.pid) }
    }

    /// A notice can wait behind other work, such as Latch's own menu closing, and arrive about
    /// a second after the app has gone again.
    private nonisolated static func surfaced(_ app: AppRef) -> LockEvent {
        ProcessControl.hasLeft(app) ? .surfacedAndGone(app) : .surfaced(app)
    }
}

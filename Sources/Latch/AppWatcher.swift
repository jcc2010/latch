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
        observe(NSWorkspace.didActivateApplicationNotification) { .surfaced($0) }
        observe(NSWorkspace.didUnhideApplicationNotification) { .surfaced($0) }
        observe(NSWorkspace.didTerminateApplicationNotification) { .terminated(pid: $0.pid) }
    }
}

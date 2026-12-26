import AppKit
import LatchCore

/// Signals, hides and shows other apps. Every call first checks that the pid is still the app
/// it was recorded as, because a pid can be reused.
enum ProcessControl {
    static func ref(_ app: NSRunningApplication) -> AppRef? {
        guard let id = app.bundleIdentifier, id != Bundle.main.bundleIdentifier else { return nil }
        return AppRef(bundleID: id, pid: app.processIdentifier, name: app.localizedName ?? id)
    }

    static func bundleID(of pid: pid_t) -> String? {
        running(pid)?.bundleIdentifier
    }

    static func runningProtected(_ ids: Set<String>) -> [AppRef] {
        NSWorkspace.shared.runningApplications.compactMap(ref).filter { ids.contains($0.bundleID) }
    }

    static func freeze(_ app: AppRef) { signal(app, SIGSTOP) }
    static func resume(_ app: AppRef) { signal(app, SIGCONT) }
    /// Only for an app frozen at launch: it cannot answer a polite quit and has done nothing yet.
    static func kill(_ app: AppRef) { signal(app, SIGKILL) }

    static func hide(_ app: AppRef) { checked(app)?.hide() }
    static func unhide(_ app: AppRef) { checked(app)?.unhide() }

    /// Goes through Launch Services: a background app cannot reliably activate another one directly.
    static func show(_ app: AppRef) {
        guard let target = checked(app) else { return }
        target.unhide()
        guard let url = target.bundleURL else { return }
        let config = NSWorkspace.OpenConfiguration()
        config.activates = true
        NSWorkspace.shared.openApplication(at: url, configuration: config)
    }

    /// Gone means hidden according to the app and with no window left on screen. `isHidden`
    /// alone turns true about 50 ms before the windows leave, and sometimes they never do.
    static func look(_ app: AppRef) -> HideJob.Look {
        guard let target = checked(app) else { return .gone }
        guard target.isHidden else { return .onScreen }
        return hasWindowOnScreen(app.pid) ? .hiddenButOnScreen : .gone
    }

    /// Neither in front nor on screen.
    static func hasLeft(_ app: AppRef) -> Bool {
        checked(app)?.isActive != true && look(app) == .gone
    }

    private static func hasWindowOnScreen(_ pid: pid_t) -> Bool {
        let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID)
            as? [[String: Any]] ?? []
        return windows.contains {
            $0[kCGWindowOwnerPID as String] as? pid_t == pid && $0[kCGWindowLayer as String] as? Int == 0
        }
    }

    private static func signal(_ app: AppRef, _ number: Int32) {
        guard checked(app) != nil else { return }
        Darwin.kill(app.pid, number)
    }

    private static func checked(_ app: AppRef) -> NSRunningApplication? {
        guard let target = running(app.pid), target.bundleIdentifier == app.bundleID else { return nil }
        return target
    }

    private static func running(_ pid: pid_t) -> NSRunningApplication? {
        NSRunningApplication(processIdentifier: pid)
    }
}

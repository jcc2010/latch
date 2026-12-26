import Foundation

public struct AppRef: Hashable, Sendable, Codable {
    public let bundleID: String
    public let pid: pid_t
    public let name: String

    public init(bundleID: String, pid: pid_t, name: String) {
        self.bundleID = bundleID
        self.pid = pid
        self.name = name
    }
}

public enum LockEvent: Sendable {
    /// Latch has started; these protected apps were already running.
    case started(running: [AppRef])
    case willLaunch(AppRef)
    /// Activated or unhidden.
    case surfaced(AppRef)
    /// The same, noticed so late that the app has already left the front and the screen.
    case surfacedAndGone(AppRef)
    case terminated(pid: pid_t)
    case authFinished(promptID: Int, success: Bool)
    /// Screen lock, display sleep, screen saver, session switch or idle.
    case lockTrigger
    case lockAllRequested
    case protectedSetChanged(Set<String>, running: [AppRef])
    case quitting
}

public enum LockAction: Equatable, Sendable {
    case freeze(AppRef)
    case resume(AppRef)
    case kill(AppRef)
    /// Cover the screen until the app's windows are gone.
    case coverAndHide(AppRef)
    case hide(AppRef)
    /// Unhide and bring forward.
    case show(AppRef)
    case prompt(id: Int, app: AppRef)
    case cancelPrompt(id: Int)
    /// The full set of apps frozen now.
    case recordFrozen([AppRef])
}

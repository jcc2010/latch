import AppKit
import ServiceManagement

/// The launch agent that starts Latch at login and brings it back if it is killed.
@MainActor
enum KeepAlive {
    static let label = "com.wyome.latch.agent"

    private static var service: SMAppService { .agent(plistName: "\(label).plist") }

    /// True in the copy that launchd started, false in one opened by hand.
    static var isAgentCopy: Bool { ProcessInfo.processInfo.environment["XPC_SERVICE_NAME"] == label }

    /// Starts launchd's copy and waits until it is running. False if it does not come up, for
    /// example because the owner turned Latch off in System Settings; the caller then stays on guard.
    static func handOver() async -> Bool {
        let service = service
        do {
            // A registration left from an older copy of the app does not start the new one. The
            // async form returns once the old job is gone; registering before that can lose both.
            if service.status == .enabled { try await service.unregister() }
            try service.register()
        } catch {
            NSLog("Latch: could not register the launch agent: %@", "\(error)")
            return false
        }
        for _ in 0..<50 {
            if anotherCopyIsRunning { return true }
            try? await Task.sleep(for: .milliseconds(100))
        }
        NSLog("Latch: the launch agent did not start; carrying on without it")
        turnOff()   // or a late start would leave two copies on guard
        return false
    }

    /// macOS also ends the agent's running copy, so this must be the last thing that copy does.
    static func turnOff() {
        do { try service.unregister() } catch { NSLog("Latch: could not remove the launch agent: %@", "\(error)") }
    }

    static var anotherCopyIsRunning: Bool {
        guard let id = Bundle.main.bundleIdentifier else { return false }
        return NSRunningApplication.runningApplications(withBundleIdentifier: id).contains { $0 != .current }
    }
}

import AppKit
import LatchCore

/// Owns the lock rules and carries out what they decide.
@MainActor
final class Coordinator {
    let settings: LatchSettings
    let authenticator = Authenticator()
    /// Called after everything has been locked.
    var onLock: (@MainActor () -> Void)?

    private let record: FrozenRecord
    private let hider = Hider()
    private var engine: LockEngine
    private var watcher: AppWatcher?
    private var triggers: LockTriggers?
    /// The lock rules' prompt id, and the authenticator's id for the same prompt.
    private var shown: (engineID: Int, authID: Int)?

    init(settings: LatchSettings, record: FrozenRecord) {
        self.settings = settings
        self.record = record
        engine = LockEngine(protected: settings.protectedBundleIDs)
    }

    func start() {
        let protected = settings.protectedBundleIDs
        // Left frozen by a Latch that died. One no longer protected is simply let go.
        for app in record.recover(currentBundleID: ProcessControl.bundleID) {
            if protected.contains(app.bundleID) { send(.willLaunch(app)) } else { ProcessControl.resume(app) }
        }
        watcher = AppWatcher { [weak self] in self?.receive($0) }
        triggers = LockTriggers(settings: settings) { [weak self] in self?.lock(.lockTrigger) }
        send(.started(running: ProcessControl.runningProtected(protected)))
    }

    func setProtected(_ ids: Set<String>) {
        settings.protectedBundleIDs = ids
        hider.stopAll { !ids.contains($0.bundleID) }
        send(.protectedSetChanged(ids, running: ProcessControl.runningProtected(ids)))
    }

    private func receive(_ event: LockEvent) {
        if case .surfaced(let app) = event, hider.isSettling(app.pid) {
            hider.hide(app, covered: false)
        } else {
            send(event)
        }
    }

    func lockAll() { lock(.lockAllRequested) }

    private func lock(_ event: LockEvent) {
        send(event)
        onLock?()
    }

    func send(_ event: LockEvent) {
        for action in engine.handle(event) { perform(action) }
    }

    private func perform(_ action: LockAction) {
        switch action {
        case .freeze(let app): ProcessControl.freeze(app)
        case .resume(let app): ProcessControl.resume(app)
        case .kill(let app): ProcessControl.kill(app)
        case .coverAndHide(let app): hider.hide(app, covered: true)
        case .hide(let app): hider.hide(app, covered: false)
        case .show(let app):
            hider.stop(app.pid)
            ProcessControl.show(app)
        case .prompt(let id, let app):
            let authID = authenticator.prompt(reason: "unlock \(app.name)") { [weak self] success in
                self?.hider.promptIsUp = false
                self?.send(.authFinished(promptID: id, success: success))
            }
            shown = (id, authID)
            hider.promptIsUp = true
        case .cancelPrompt(let id):
            if let shown, shown.engineID == id {
                authenticator.cancel(shown.authID)
                hider.promptIsUp = false
            }
        case .recordFrozen(let apps):
            do { try record.write(apps) } catch { NSLog("Latch: could not record frozen apps: %@", "\(error)") }
        }
    }
}

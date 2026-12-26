import AppKit
import LatchCore

/// Hides apps and makes sure they stay hidden: an activation is followed by an unhide, and
/// sometimes by a second pair. `HideJob` holds the timing rules.
@MainActor
final class Hider {
    private let cover = CoverWindow()
    private var jobs: [pid_t: (app: AppRef, job: HideJob)] = [:]
    private var timer: Timer?
    /// The cover may stay up for as long as there is a prompt to answer.
    var promptIsUp = false {
        didSet { updateCover() }
    }

    private var now: Double { ProcessInfo.processInfo.systemUptime }

    func hide(_ app: AppRef, covered: Bool) {
        if jobs[app.pid] == nil {
            jobs[app.pid] = (app, HideJob(covered: covered, now: now))
        } else {
            jobs[app.pid]?.job.requestAgain(covered: covered, now: now)
        }
        updateCover()
        ProcessControl.hide(app)
        guard timer == nil else { return }
        let new = Timer(timeInterval: 0.01, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        // .common: the cover must come down even while a menu is open.
        RunLoop.main.add(new, forMode: .common)
        timer = new
    }

    /// The app was unlocked: stop hiding it.
    func stop(_ pid: pid_t) {
        jobs[pid] = nil
        updateCover()
    }

    func stopAll(where matches: (AppRef) -> Bool) {
        jobs = jobs.filter { !matches($0.value.app) }
        updateCover()
    }

    /// True if this activation follows from Latch hiding or showing apps, not from somebody opening one.
    func isSettling(_ pid: pid_t) -> Bool {
        jobs[pid]?.job.isSettling(now: now) ?? false
    }

    private func tick() {
        for pid in Array(jobs.keys) {
            guard let app = jobs[pid]?.app else { continue }
            switch jobs[pid]?.job.step(ProcessControl.look(app), now: now) {
            case .hideAgain: ProcessControl.hide(app)
            case .unhide: ProcessControl.unhide(app)
            case .done: jobs[pid] = nil
            case .wait, nil: break
            }
        }
        updateCover()
    }

    private func updateCover() {
        if jobs.values.contains(where: { $0.job.wantsCover(now: now, promptIsUp: promptIsUp) }) { cover.show() } else { cover.hide() }
        if jobs.isEmpty {
            timer?.invalidate()
            timer = nil
        }
    }
}

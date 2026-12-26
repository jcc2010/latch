import Foundation

/// The lock rules: events in, actions out. Knows nothing about AppKit.
public struct LockEngine {
    private enum State { case frozen, hidden, unlocked }

    private struct Entry {
        let app: AppRef
        var state: State
    }

    private var protected: Set<String>
    /// Running protected apps, in the order they were first seen.
    private var entries: [Entry] = []
    /// Apps waiting for a prompt, first in first out.
    private var queue: [pid_t] = []
    private var current: (id: Int, pid: pid_t)?
    private var lastPromptID = 0

    public init(protected: Set<String>) {
        self.protected = protected
    }

    /// A protected app is locked unless an instance of it has been unlocked.
    public func isLocked(_ bundleID: String) -> Bool {
        guard protected.contains(bundleID) else { return false }
        let running = entries.filter { $0.app.bundleID == bundleID }
        return running.isEmpty || running.contains { $0.state != .unlocked }
    }

    public mutating func handle(_ event: LockEvent) -> [LockAction] {
        switch event {
        case .started(let running):
            return hideNewcomers(running)

        case .willLaunch(let app):
            guard protected.contains(app.bundleID) else { return [] }
            entries.removeAll { $0.app.pid == app.pid }
            entries.append(Entry(app: app, state: .frozen))
            queue.append(app.pid)
            // Recorded first: if Latch dies between the two, the app can still be found and resumed.
            return [recordFrozen(), .freeze(app)] + nextPrompt()

        case .surfaced(let app):
            return surfaced(app, isGone: false)

        case .surfacedAndGone(let app):
            return surfaced(app, isGone: true)

        case .terminated(let pid):
            guard let entry = entry(pid) else { return [] }
            var actions = dropPrompt(for: pid)
            entries.removeAll { $0.app.pid == pid }
            if entry.state == .frozen { actions.append(recordFrozen()) }
            return actions + nextPrompt()

        case .authFinished(let id, let success):
            guard let prompt = current, prompt.id == id else { return [] }
            current = nil
            return finishAuth(pid: prompt.pid, success: success) + nextPrompt()

        case .lockTrigger, .lockAllRequested:
            return lockEverything()

        case .protectedSetChanged(let new, let running):
            return changeProtected(to: new, running: running)

        case .quitting:
            var actions = cancelCurrent()
            queue = []
            let frozen = entries.filter { $0.state == .frozen }
            entries.removeAll { $0.state == .frozen }
            actions += frozen.map { .resume($0.app) }
            if !frozen.isEmpty { actions.append(recordFrozen()) }
            return actions
        }
    }

    // MARK: event handling

    private mutating func surfaced(_ app: AppRef, isGone: Bool) -> [LockAction] {
        guard protected.contains(app.bundleID) else { return [] }
        switch entry(app.pid)?.state {
        case .unlocked, .frozen:
            // A frozen app has no window yet, and could not act on a request to hide.
            return []
        case nil:
            entries.append(Entry(app: app, state: .hidden))
        case .hidden:
            break
        }
        // Nobody is looking at it: after a lock, macOS briefly activates the next app in line.
        if isGone { return [.hide(app)] }
        if current?.pid != app.pid, !queue.contains(app.pid) { queue.append(app.pid) }
        return [.coverAndHide(app)] + nextPrompt()
    }

    private mutating func finishAuth(pid: pid_t, success: Bool) -> [LockAction] {
        guard let i = entries.firstIndex(where: { $0.app.pid == pid }) else { return [] }
        let (app, state) = (entries[i].app, entries[i].state)
        switch (state, success) {
        case (.frozen, true):
            entries[i].state = .unlocked
            return [.resume(app), recordFrozen()]
        case (.frozen, false):
            entries.remove(at: i)
            return [.kill(app), recordFrozen()]
        case (_, true):
            entries[i].state = .unlocked
            return [.show(app)]
        case (_, false):
            return []
        }
    }

    /// A lock counts as a failed prompt for every app still waiting on one.
    private mutating func lockEverything() -> [LockAction] {
        var actions = cancelCurrent()
        queue = []
        let frozen = entries.filter { $0.state == .frozen }
        entries.removeAll { $0.state == .frozen }
        actions += frozen.map { .kill($0.app) }
        if !frozen.isEmpty { actions.append(recordFrozen()) }
        for i in entries.indices where entries[i].state == .unlocked {
            entries[i].state = .hidden
            actions.append(.hide(entries[i].app))
        }
        return actions
    }

    private mutating func changeProtected(to new: Set<String>, running: [AppRef]) -> [LockAction] {
        protected = new
        let released = entries.filter { !new.contains($0.app.bundleID) }
        var actions = released.flatMap { dropPrompt(for: $0.app.pid) }
        entries.removeAll { !new.contains($0.app.bundleID) }
        let frozen = released.filter { $0.state == .frozen }
        actions += frozen.map { .resume($0.app) }
        if !frozen.isEmpty { actions.append(recordFrozen()) }
        return actions + hideNewcomers(running) + nextPrompt()
    }

    private mutating func hideNewcomers(_ running: [AppRef]) -> [LockAction] {
        let new = running.filter { protected.contains($0.bundleID) && entry($0.pid) == nil }
        entries += new.map { Entry(app: $0, state: .hidden) }
        return new.map { .hide($0) }
    }

    // MARK: prompts

    private mutating func nextPrompt() -> [LockAction] {
        guard current == nil, !queue.isEmpty, let app = entry(queue.removeFirst())?.app else { return [] }
        lastPromptID += 1
        current = (lastPromptID, app.pid)
        return [.prompt(id: lastPromptID, app: app)]
    }

    private mutating func dropPrompt(for pid: pid_t) -> [LockAction] {
        queue.removeAll { $0 == pid }
        return current?.pid == pid ? cancelCurrent() : []
    }

    private mutating func cancelCurrent() -> [LockAction] {
        guard let id = current?.id else { return [] }
        current = nil
        return [.cancelPrompt(id: id)]
    }

    // MARK: lookups

    private func entry(_ pid: pid_t) -> Entry? { entries.first { $0.app.pid == pid } }

    private func recordFrozen() -> LockAction {
        .recordFrozen(entries.filter { $0.state == .frozen }.map(\.app))
    }
}

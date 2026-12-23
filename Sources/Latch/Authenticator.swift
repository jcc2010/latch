import LocalAuthentication

/// Touch ID with the login password as fallback. Shows one prompt at a time; others wait.
@MainActor
final class Authenticator {
    private struct Request {
        let id: Int
        let reason: String
        let completion: @MainActor (Bool) -> Void
    }

    private var waiting: [Request] = []
    private var active: (request: Request, context: LAContext)?
    private var nextID = 0

    /// macOS shows the reason as "Latch is trying to <reason>." Returns an id for `cancel`.
    @discardableResult
    func prompt(reason: String, completion: @escaping @MainActor (Bool) -> Void) -> Int {
        nextID += 1
        waiting.append(Request(id: nextID, reason: reason, completion: completion))
        showNext()
        return nextID
    }

    /// Takes the prompt down. Its completion is not called.
    func cancel(_ id: Int) {
        waiting.removeAll { $0.id == id }
        guard let active, active.request.id == id else { return }
        self.active = nil
        active.context.invalidate()
        showNext()
    }

    private func showNext() {
        guard active == nil, !waiting.isEmpty else { return }
        let request = waiting.removeFirst()
        let context = LAContext()
        active = (request, context)
        let id = request.id
        context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: request.reason) { success, _ in
            Task { @MainActor in self.finished(id, success) }
        }
    }

    private func finished(_ id: Int, _ success: Bool) {
        guard let active, active.request.id == id else { return }
        self.active = nil
        active.request.completion(success)
        showNext()
    }
}

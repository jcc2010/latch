/// When to hide an app again, when it is safely gone, and when the cover must come down.
/// Times are in seconds on any clock that only moves forward.
public struct HideJob: Sendable {
    public enum Step: Equatable, Sendable { case wait, hideAgain, done }

    /// Windows must be gone for this long.
    private static let settle = 0.06
    /// The unhide that follows an activation arrives within this time.
    private static let minimum = 0.25
    /// The longest the cover may stay up, and when hiding slows down.
    private static let limit = 3.0
    private static let slowRetry = 1.0
    /// Hiding one app on a lock can activate the next one within this time.
    private static let lockSettle = 0.5

    private let started: Double
    private var requested: Double
    private var coverStarted: Double?
    private var clearSince: Double?
    private var lastHide: Double

    public init(covered: Bool, now: Double) {
        started = now
        requested = now
        coverStarted = covered ? now : nil
        lastHide = now
    }

    /// The app came forward again while it was being hidden. The cover's time is not extended.
    public mutating func requestAgain(covered: Bool, now: Double) {
        requested = now
        clearSince = nil
        lastHide = now
        if covered, coverStarted == nil { coverStarted = now }
    }

    public func wantsCover(now: Double) -> Bool {
        guard let coverStarted else { return false }
        return now - coverStarted < Self.limit
    }

    public func isSettlingAfterLock(now: Double) -> Bool {
        coverStarted == nil && now - started < Self.lockSettle
    }

    /// Never gives up on an app that will not hide: it only slows down.
    public mutating func step(isGone: Bool, now: Double) -> Step {
        if isGone {
            let since = clearSince ?? now
            clearSince = since
            return now - since >= Self.settle && now - requested >= Self.minimum ? .done : .wait
        }
        clearSince = nil
        if now - started > Self.limit, now - lastHide < Self.slowRetry { return .wait }
        lastHide = now
        return .hideAgain
    }
}

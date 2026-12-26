/// When to hide an app again, when it is safely gone, and when the cover must come down.
/// Times are in seconds on any clock that only moves forward.
public struct HideJob: Sendable {
    public enum Step: Equatable, Sendable { case wait, hideAgain, unhide, done }
    /// `hiddenButOnScreen`: macOS counts the app as hidden, but a window is still up.
    public enum Look: Equatable, Sendable { case onScreen, hiddenButOnScreen, gone }

    /// Windows must be gone for this long.
    private static let settle = 0.06
    /// The unhide that follows an activation arrives within this time.
    private static let minimum = 0.25
    /// The longest the cover may stay up without a prompt, and when hiding slows down.
    private static let limit = 3.0
    private static let slowRetry = 1.0
    /// Hiding one app on a lock can activate the next one within this time. The notice that
    /// follows Latch's own unhide arrives within it too.
    private static let noticeSettle = 0.5
    /// Hidden with a window still up for this long means stuck: more requests to hide do nothing.
    private static let stuckLimit = 0.3

    private let started: Double
    private var requested: Double
    private var coverStarted: Double?
    private var clearSince: Double?
    private var lastHide: Double
    private var stuckSince: Double?
    private var unhidden: Double?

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

    /// A prompt gives the owner a way out, so the cover can stay for as long as one is up.
    public func wantsCover(now: Double, promptIsUp: Bool) -> Bool {
        guard let coverStarted else { return false }
        return promptIsUp || now - coverStarted < Self.limit
    }

    /// True while a notice about the app is Latch's own doing, not somebody opening it.
    public func isSettling(now: Double) -> Bool {
        if let unhidden, now - unhidden < Self.noticeSettle { return true }
        return coverStarted == nil && now - started < Self.noticeSettle
    }

    /// Never gives up on an app that will not hide: it only slows down.
    public mutating func step(_ look: Look, now: Double) -> Step {
        if look == .gone {
            stuckSince = nil
            let since = clearSince ?? now
            clearSince = since
            return now - since >= Self.settle && now - requested >= Self.minimum ? .done : .wait
        }
        clearSince = nil
        if look == .hiddenButOnScreen {
            let since = stuckSince ?? now
            stuckSince = since
            if now - since >= Self.stuckLimit {
                stuckSince = nil
                unhidden = now
                lastHide = -.infinity   // hide again at once, however slow the retries have become
                return .unhide
            }
        } else {
            stuckSince = nil
        }
        if now - started > Self.limit, now - lastHide < Self.slowRetry { return .wait }
        lastHide = now
        return .hideAgain
    }
}

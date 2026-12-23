/// Says "lock now" once each time idle time crosses the threshold.
public struct IdleGate {
    private var fired = false

    public init() {}

    public mutating func shouldFire(idleSeconds: Double, thresholdMinutes: Int) -> Bool {
        guard thresholdMinutes > 0, idleSeconds >= Double(thresholdMinutes * 60) else {
            fired = false
            return false
        }
        defer { fired = true }
        return !fired
    }
}

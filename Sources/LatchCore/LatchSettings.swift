import Foundation

public final class LatchSettings {
    public static let idleRange = 0...120

    private enum Key {
        static let protected = "protectedBundleIDs"
        static let idle = "idleMinutes"
        static let login = "startAtLogin"
        static let firstRun = "hasCompletedFirstRun"
    }

    private let defaults: UserDefaults

    public init(defaults: UserDefaults) {
        self.defaults = defaults
        defaults.register(defaults: [Key.idle: 5, Key.login: true])
    }

    public var protectedBundleIDs: Set<String> {
        get { Set(defaults.stringArray(forKey: Key.protected) ?? []) }
        set { defaults.set(newValue.sorted(), forKey: Key.protected) }
    }

    /// Minutes without input before everything locks. 0 turns the rule off.
    public var idleMinutes: Int {
        get { Self.clamp(defaults.integer(forKey: Key.idle)) }
        set { defaults.set(Self.clamp(newValue), forKey: Key.idle) }
    }

    public var startAtLogin: Bool {
        get { defaults.bool(forKey: Key.login) }
        set { defaults.set(newValue, forKey: Key.login) }
    }

    public var hasCompletedFirstRun: Bool {
        get { defaults.bool(forKey: Key.firstRun) }
        set { defaults.set(newValue, forKey: Key.firstRun) }
    }

    private static func clamp(_ n: Int) -> Int { min(max(n, idleRange.lowerBound), idleRange.upperBound) }
}

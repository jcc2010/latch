import XCTest
@testable import LatchCore

final class LatchSettingsTests: XCTestCase {
    let suite = "latch-tests-\(UUID().uuidString)"
    var defaults: UserDefaults { UserDefaults(suiteName: suite)! }

    override func tearDown() { UserDefaults.standard.removePersistentDomain(forName: suite) }

    func testDefaults() {
        let s = LatchSettings(defaults: defaults)
        XCTAssertEqual(s.protectedBundleIDs, [])
        XCTAssertEqual(s.idleMinutes, 5)
        XCTAssertTrue(s.startAtLogin)
        XCTAssertFalse(s.hasCompletedFirstRun)
    }

    func testIdleMinutesClamped() {
        let s = LatchSettings(defaults: defaults)
        s.idleMinutes = -1
        XCTAssertEqual(s.idleMinutes, 0)
        s.idleMinutes = 999
        XCTAssertEqual(s.idleMinutes, 120)
    }

    func testValuesPersistAcrossInstances() {
        let s = LatchSettings(defaults: defaults)
        s.protectedBundleIDs = ["com.apple.mail", "com.apple.Notes"]
        s.idleMinutes = 0
        s.startAtLogin = false
        s.hasCompletedFirstRun = true
        let again = LatchSettings(defaults: defaults)
        XCTAssertEqual(again.protectedBundleIDs, ["com.apple.mail", "com.apple.Notes"])
        XCTAssertEqual(again.idleMinutes, 0)
        XCTAssertFalse(again.startAtLogin)
        XCTAssertTrue(again.hasCompletedFirstRun)
    }
}

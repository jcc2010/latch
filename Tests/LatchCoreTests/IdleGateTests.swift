import XCTest
@testable import LatchCore

final class IdleGateTests: XCTestCase {
    func testFiresOnceOnCrossing() {
        var g = IdleGate()
        XCTAssertFalse(g.shouldFire(idleSeconds: 299, thresholdMinutes: 5))
        XCTAssertTrue(g.shouldFire(idleSeconds: 300, thresholdMinutes: 5))
        XCTAssertFalse(g.shouldFire(idleSeconds: 315, thresholdMinutes: 5))
    }

    func testRearmsAfterInput() {
        var g = IdleGate()
        XCTAssertTrue(g.shouldFire(idleSeconds: 300, thresholdMinutes: 5))
        XCTAssertFalse(g.shouldFire(idleSeconds: 2, thresholdMinutes: 5))
        XCTAssertTrue(g.shouldFire(idleSeconds: 301, thresholdMinutes: 5))
    }

    func testZeroNeverFires() {
        var g = IdleGate()
        XCTAssertFalse(g.shouldFire(idleSeconds: 0, thresholdMinutes: 0))
        XCTAssertFalse(g.shouldFire(idleSeconds: 100_000, thresholdMinutes: 0))
        // and turning the rule back on works
        XCTAssertTrue(g.shouldFire(idleSeconds: 100_000, thresholdMinutes: 5))
    }
}

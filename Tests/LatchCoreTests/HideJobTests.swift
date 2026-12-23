import XCTest
@testable import LatchCore

final class HideJobTests: XCTestCase {
    func testDoneOnlyAfterTheWindowsHaveStayedAwayAndTheUnhideHasHadTime() {
        var job = HideJob(covered: true, now: 0)
        XCTAssertEqual(job.step(isGone: true, now: 0.10), .wait)
        XCTAssertEqual(job.step(isGone: true, now: 0.20), .wait)   // settled, but an unhide may still come
        XCTAssertEqual(job.step(isGone: false, now: 0.22), .hideAgain)
        XCTAssertEqual(job.step(isGone: true, now: 0.26), .wait)   // must settle afresh
        XCTAssertEqual(job.step(isGone: true, now: 0.33), .done)
    }

    /// The owner must never be left behind a blank screen, and the app must never be left unguarded.
    func testCoverDropsAtTheLimitButHidingGoesOnUntilTheAppIsGone() {
        var job = HideJob(covered: true, now: 0)
        XCTAssertTrue(job.wantsCover(now: 2.9))
        XCTAssertFalse(job.wantsCover(now: 3.0))
        XCTAssertEqual(job.step(isGone: false, now: 3.0), .hideAgain)
        XCTAssertEqual(job.step(isGone: false, now: 3.5), .wait)   // slower now: once a second
        XCTAssertEqual(job.step(isGone: false, now: 4.0), .hideAgain)
        XCTAssertEqual(job.step(isGone: false, now: 600), .hideAgain)
        XCTAssertEqual(job.step(isGone: true, now: 600.1), .wait)
        XCTAssertEqual(job.step(isGone: true, now: 600.2), .done)
    }

    func testAnAppThatKeepsComingBackCannotHoldTheCoverUp() {
        var job = HideJob(covered: true, now: 0)
        job.requestAgain(covered: true, now: 2.5)
        XCTAssertFalse(job.wantsCover(now: 3.0))
    }

    func testACoverAskedForLaterGetsItsOwnTime() {
        var job = HideJob(covered: false, now: 0)
        XCTAssertFalse(job.wantsCover(now: 0.1))
        job.requestAgain(covered: true, now: 10)
        XCTAssertTrue(job.wantsCover(now: 12.9))
        XCTAssertFalse(job.wantsCover(now: 13))
    }

    /// Hiding one app on a lock makes macOS activate another. That is not the owner asking for it.
    func testActivationJustAfterALockIsNotARequest() {
        let locked = HideJob(covered: false, now: 0)
        XCTAssertTrue(locked.isSettlingAfterLock(now: 0.4))
        XCTAssertFalse(locked.isSettlingAfterLock(now: 0.5))
        XCTAssertFalse(HideJob(covered: true, now: 0).isSettlingAfterLock(now: 0.1))
    }
}

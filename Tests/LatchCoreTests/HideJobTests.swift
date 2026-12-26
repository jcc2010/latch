import XCTest
@testable import LatchCore

final class HideJobTests: XCTestCase {
    func testDoneOnlyAfterTheWindowsHaveStayedAwayAndTheUnhideHasHadTime() {
        var job = HideJob(covered: true, now: 0)
        XCTAssertEqual(job.step(.gone, now: 0.10), .wait)
        XCTAssertEqual(job.step(.gone, now: 0.20), .wait)   // settled, but an unhide may still come
        XCTAssertEqual(job.step(.onScreen, now: 0.22), .hideAgain)
        XCTAssertEqual(job.step(.gone, now: 0.26), .wait)   // must settle afresh
        XCTAssertEqual(job.step(.gone, now: 0.33), .done)
    }

    /// The owner must never be left behind a blank screen, and the app must never be left unguarded.
    func testCoverDropsAtTheLimitButHidingGoesOnUntilTheAppIsGone() {
        var job = HideJob(covered: true, now: 0)
        XCTAssertTrue(job.wantsCover(now: 2.9, promptIsUp: false))
        XCTAssertFalse(job.wantsCover(now: 3.0, promptIsUp: false))
        XCTAssertEqual(job.step(.onScreen, now: 3.0), .hideAgain)
        XCTAssertEqual(job.step(.onScreen, now: 3.5), .wait)   // slower now: once a second
        XCTAssertEqual(job.step(.onScreen, now: 4.0), .hideAgain)
        XCTAssertEqual(job.step(.onScreen, now: 600), .hideAgain)
        XCTAssertEqual(job.step(.gone, now: 600.1), .wait)
        XCTAssertEqual(job.step(.gone, now: 600.2), .done)
    }

    func testAnAppThatKeepsComingBackCannotHoldTheCoverUp() {
        var job = HideJob(covered: true, now: 0)
        job.requestAgain(covered: true, now: 2.5)
        XCTAssertFalse(job.wantsCover(now: 3.0, promptIsUp: false))
    }

    func testACoverAskedForLaterGetsItsOwnTime() {
        var job = HideJob(covered: false, now: 0)
        XCTAssertFalse(job.wantsCover(now: 0.1, promptIsUp: false))
        job.requestAgain(covered: true, now: 10)
        XCTAssertTrue(job.wantsCover(now: 12.9, promptIsUp: false))
        XCTAssertFalse(job.wantsCover(now: 13, promptIsUp: false))
    }

    /// Hiding one app on a lock makes macOS activate another. That is not the owner asking for it.
    func testActivationJustAfterALockIsNotARequest() {
        let locked = HideJob(covered: false, now: 0)
        XCTAssertTrue(locked.isSettling(now: 0.4))
        XCTAssertFalse(locked.isSettling(now: 0.5))
        XCTAssertFalse(HideJob(covered: true, now: 0).isSettling(now: 0.1))
    }

    /// Seen with Messages on 26 Dec 2026: marked hidden with its window still up, it ignored
    /// some 320 requests to hide. Showing it first clears that.
    func testAnAppMarkedHiddenWithItsWindowStillUpIsShownSoThatItCanBeHidden() {
        var job = HideJob(covered: true, now: 0)
        XCTAssertEqual(job.step(.hiddenButOnScreen, now: 0.1), .hideAgain)
        XCTAssertEqual(job.step(.hiddenButOnScreen, now: 0.3), .hideAgain)   // windows often leave this late
        XCTAssertEqual(job.step(.hiddenButOnScreen, now: 0.41), .unhide)
        XCTAssertEqual(job.step(.onScreen, now: 0.42), .hideAgain)
        XCTAssertEqual(job.step(.hiddenButOnScreen, now: 0.5), .hideAgain)   // timed afresh
        XCTAssertEqual(job.step(.hiddenButOnScreen, now: 0.81), .unhide)
    }

    func testAStuckAppIsHiddenAtOnceAfterBeingShownEvenWhenRetriesHaveSlowed() {
        var job = HideJob(covered: true, now: 0)
        XCTAssertEqual(job.step(.hiddenButOnScreen, now: 10), .hideAgain)
        XCTAssertEqual(job.step(.hiddenButOnScreen, now: 10.31), .unhide)
        XCTAssertEqual(job.step(.onScreen, now: 10.32), .hideAgain)
    }

    /// Latch showing the app itself must not look like somebody opening it.
    func testTheNoticeThatFollowsLatchsOwnUnhideIsNotARequest() {
        var job = HideJob(covered: true, now: 0)
        _ = job.step(.hiddenButOnScreen, now: 1)
        XCTAssertFalse(job.isSettling(now: 1.3))
        XCTAssertEqual(job.step(.hiddenButOnScreen, now: 1.31), .unhide)
        XCTAssertTrue(job.isSettling(now: 1.7))
        XCTAssertFalse(job.isSettling(now: 1.9))
    }

    /// The prompt offers a way out, so the app need not be shown behind it.
    func testTheCoverStaysPastTheLimitWhileThePromptIsUp() {
        let job = HideJob(covered: true, now: 0)
        XCTAssertTrue(job.wantsCover(now: 50, promptIsUp: true))
        XCTAssertFalse(job.wantsCover(now: 50, promptIsUp: false))
        XCTAssertFalse(HideJob(covered: false, now: 0).wantsCover(now: 1, promptIsUp: true))
    }
}

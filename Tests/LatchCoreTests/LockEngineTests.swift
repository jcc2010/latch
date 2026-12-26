import XCTest
@testable import LatchCore

final class LockEngineTests: XCTestCase {
    let mail = AppRef(bundleID: "com.apple.mail", pid: 100, name: "Mail")
    let messages = AppRef(bundleID: "com.apple.MobileSMS", pid: 200, name: "Messages")
    let notes = AppRef(bundleID: "com.apple.Notes", pid: 300, name: "Notes")

    func engine() -> LockEngine { LockEngine(protected: [mail.bundleID, messages.bundleID]) }

    /// Mail launched and unlocked.
    func unlockedMail() -> LockEngine {
        var e = engine()
        _ = e.handle(.willLaunch(mail))
        _ = e.handle(.authFinished(promptID: 1, success: true))
        return e
    }

    /// Mail running, locked and hidden.
    func hiddenMail() -> LockEngine {
        var e = engine()
        _ = e.handle(.started(running: [mail]))
        return e
    }

    // MARK: launch

    func testLaunchOfProtectedAppFreezesAndPrompts() {
        var e = engine()
        XCTAssertEqual(e.handle(.willLaunch(mail)), [.recordFrozen([mail]), .freeze(mail), .prompt(id: 1, app: mail)])
        XCTAssertTrue(e.isLocked(mail.bundleID))
    }

    func testLaunchOfUnprotectedAppDoesNothing() {
        var e = engine()
        XCTAssertEqual(e.handle(.willLaunch(notes)), [])
    }

    func testAuthSuccessOnFrozenAppResumes() {
        var e = engine()
        _ = e.handle(.willLaunch(mail))
        XCTAssertEqual(e.handle(.authFinished(promptID: 1, success: true)), [.resume(mail), .recordFrozen([])])
        XCTAssertFalse(e.isLocked(mail.bundleID))
    }

    func testAuthFailureOnFrozenAppKills() {
        var e = engine()
        _ = e.handle(.willLaunch(mail))
        XCTAssertEqual(e.handle(.authFinished(promptID: 1, success: false)), [.kill(mail), .recordFrozen([])])
    }

    // MARK: locking again

    func testStartedHidesRunningProtectedApps() {
        var e = engine()
        XCTAssertEqual(e.handle(.started(running: [mail, notes])), [.hide(mail)])
        XCTAssertTrue(e.isLocked(mail.bundleID))
    }

    func testLockTriggerHidesUnlockedApps() {
        var e = unlockedMail()
        XCTAssertEqual(e.handle(.lockTrigger), [.hide(mail)])
        XCTAssertTrue(e.isLocked(mail.bundleID))
    }

    func testLockAllRequestedBehavesAsLockTrigger() {
        var e = unlockedMail()
        XCTAssertEqual(e.handle(.lockAllRequested), [.hide(mail)])
        XCTAssertTrue(e.isLocked(mail.bundleID))
    }

    // MARK: a locked running app

    func testSurfacedLockedAppCoversHidesAndPrompts() {
        var e = hiddenMail()
        XCTAssertEqual(e.handle(.surfaced(mail)), [.coverAndHide(mail), .prompt(id: 1, app: mail)])
    }

    func testSurfacedUnlockedAppDoesNothing() {
        var e = unlockedMail()
        XCTAssertEqual(e.handle(.surfaced(mail)), [])
    }

    func testSurfacedUnprotectedAppDoesNothing() {
        var e = engine()
        XCTAssertEqual(e.handle(.surfaced(notes)), [])
    }

    func testSurfacedProtectedAppTheEngineNeverSawIsTreatedAsLocked() {
        var e = engine()
        XCTAssertEqual(e.handle(.surfaced(mail)), [.coverAndHide(mail), .prompt(id: 1, app: mail)])
    }

    /// macOS can report a frozen app as activated. It has no window, and hiding it would never finish.
    func testSurfacedFrozenAppDoesNothing() {
        var e = engine()
        _ = e.handle(.willLaunch(mail))
        XCTAssertEqual(e.handle(.surfaced(mail)), [])
    }

    func testAuthSuccessOnHiddenAppShows() {
        var e = hiddenMail()
        _ = e.handle(.surfaced(mail))
        XCTAssertEqual(e.handle(.authFinished(promptID: 1, success: true)), [.show(mail)])
        XCTAssertFalse(e.isLocked(mail.bundleID))
    }

    func testAuthFailureOnHiddenAppStaysLockedAndIsNotKilled() {
        var e = hiddenMail()
        _ = e.handle(.surfaced(mail))
        XCTAssertEqual(e.handle(.authFinished(promptID: 1, success: false)), [])
        XCTAssertTrue(e.isLocked(mail.bundleID))
        // and it can be tried again
        XCTAssertEqual(e.handle(.surfaced(mail)), [.coverAndHide(mail), .prompt(id: 2, app: mail)])
    }

    func testUnlockingOneAppLeavesOthersLocked() {
        var e = engine()
        _ = e.handle(.started(running: [mail, messages]))
        _ = e.handle(.surfaced(mail))
        _ = e.handle(.authFinished(promptID: 1, success: true))
        XCTAssertFalse(e.isLocked(mail.bundleID))
        XCTAssertTrue(e.isLocked(messages.bundleID))
    }

    // MARK: one prompt at a time

    func testSecondAppWaitsForFirstPrompt() {
        var e = engine()
        _ = e.handle(.willLaunch(mail))
        XCTAssertEqual(e.handle(.willLaunch(messages)), [.recordFrozen([mail, messages]), .freeze(messages)])
        XCTAssertEqual(e.handle(.authFinished(promptID: 1, success: true)),
                       [.resume(mail), .recordFrozen([messages]), .prompt(id: 2, app: messages)])
    }

    func testRepeatedActivationDoesNotStackPrompts() {
        var e = hiddenMail()
        _ = e.handle(.surfaced(mail))
        XCTAssertEqual(e.handle(.surfaced(mail)), [.coverAndHide(mail)])
    }

    func testRepeatedActivationOfQueuedAppDoesNotQueueItTwice() {
        var e = engine()
        _ = e.handle(.started(running: [mail, messages]))
        _ = e.handle(.surfaced(mail))
        XCTAssertEqual(e.handle(.surfaced(messages)), [.coverAndHide(messages)])
        XCTAssertEqual(e.handle(.surfaced(messages)), [.coverAndHide(messages)])
        XCTAssertEqual(e.handle(.authFinished(promptID: 1, success: true)), [.show(mail), .prompt(id: 2, app: messages)])
        XCTAssertEqual(e.handle(.authFinished(promptID: 2, success: true)), [.show(messages)])
    }

    func testStaleAuthFinishedIsIgnored() {
        var e = hiddenMail()
        _ = e.handle(.surfaced(mail))
        _ = e.handle(.lockTrigger)
        XCTAssertEqual(e.handle(.authFinished(promptID: 1, success: true)), [])
        XCTAssertTrue(e.isLocked(mail.bundleID))
    }

    // MARK: review focus

    func testTerminatedWhilePromptingCancelsPromptAndAdvancesQueue() {
        var e = engine()
        _ = e.handle(.started(running: [messages]))
        _ = e.handle(.willLaunch(mail))
        _ = e.handle(.surfaced(messages))
        XCTAssertEqual(e.handle(.terminated(pid: mail.pid)),
                       [.cancelPrompt(id: 1), .recordFrozen([]), .prompt(id: 2, app: messages)])
    }

    func testTerminatedQueuedAppIsDroppedFromTheQueue() {
        var e = engine()
        _ = e.handle(.started(running: [messages]))
        _ = e.handle(.willLaunch(mail))
        _ = e.handle(.surfaced(messages))
        XCTAssertEqual(e.handle(.terminated(pid: messages.pid)), [])
        XCTAssertEqual(e.handle(.authFinished(promptID: 1, success: true)), [.resume(mail), .recordFrozen([])])
    }

    func testTerminatedUnknownPidDoesNothing() {
        var e = engine()
        XCTAssertEqual(e.handle(.terminated(pid: 999)), [])
    }

    func testLockTriggerDuringPromptCancelsAndKeepsAppGuarded() {
        var frozen = engine()
        _ = frozen.handle(.willLaunch(mail))
        XCTAssertEqual(frozen.handle(.lockTrigger), [.cancelPrompt(id: 1), .kill(mail), .recordFrozen([])])

        var hidden = hiddenMail()
        _ = hidden.handle(.surfaced(mail))
        XCTAssertEqual(hidden.handle(.lockTrigger), [.cancelPrompt(id: 1)])
        XCTAssertTrue(hidden.isLocked(mail.bundleID))
    }

    func testLockTriggerKillsQueuedFrozenAppsAndEmptiesTheQueue() {
        var e = engine()
        _ = e.handle(.willLaunch(mail))
        _ = e.handle(.willLaunch(messages))
        XCTAssertEqual(e.handle(.lockTrigger), [.cancelPrompt(id: 1), .kill(mail), .kill(messages), .recordFrozen([])])
        // nothing is left waiting for a prompt
        XCTAssertEqual(e.handle(.authFinished(promptID: 1, success: true)), [])
    }

    func testRemovingProtectionReleasesApp() {
        var frozen = engine()
        _ = frozen.handle(.willLaunch(mail))
        XCTAssertEqual(frozen.handle(.protectedSetChanged([messages.bundleID], running: [mail])),
                       [.cancelPrompt(id: 1), .resume(mail), .recordFrozen([])])
        XCTAssertFalse(frozen.isLocked(mail.bundleID))

        var hidden = hiddenMail()
        _ = hidden.handle(.surfaced(mail))
        XCTAssertEqual(hidden.handle(.protectedSetChanged([], running: [mail])), [.cancelPrompt(id: 1)])
        XCTAssertFalse(hidden.isLocked(mail.bundleID))
        XCTAssertEqual(hidden.handle(.surfaced(mail)), [])
    }

    func testAddingProtectionHidesRunningApp() {
        var e = engine()
        XCTAssertEqual(e.handle(.protectedSetChanged([mail.bundleID, messages.bundleID, notes.bundleID], running: [notes])),
                       [.hide(notes)])
        XCTAssertTrue(e.isLocked(notes.bundleID))
    }

    func testQuittingResumesFrozenApps() {
        var e = engine()
        _ = e.handle(.willLaunch(mail))
        _ = e.handle(.willLaunch(messages))
        XCTAssertEqual(e.handle(.quitting), [.cancelPrompt(id: 1), .resume(mail), .resume(messages), .recordFrozen([])])
    }

    func testIsLockedIsFalseForUnprotectedAndTrueForProtectedNotRunning() {
        let e = engine()
        XCTAssertFalse(e.isLocked(notes.bundleID))
        XCTAssertTrue(e.isLocked(mail.bundleID))
    }

    // MARK: late notices

    /// Lock All Now hides Messages, macOS activates Mail for a moment, and the notice comes late.
    func testLateNoticeAfterALockHidesWithoutPrompting() {
        var e = unlockedMail()
        _ = e.handle(.lockAllRequested)
        XCTAssertEqual(e.handle(.surfacedAndGone(mail)), [.hide(mail)])
        XCTAssertTrue(e.isLocked(mail.bundleID))
        // The owner's own click afterwards still prompts.
        XCTAssertEqual(e.handle(.surfaced(mail)), [.coverAndHide(mail), .prompt(id: 2, app: mail)])
    }

    func testLateNoticeForAnAppNotSeenBeforeLocksIt() {
        var e = engine()
        XCTAssertEqual(e.handle(.surfacedAndGone(mail)), [.hide(mail)])
        XCTAssertEqual(e.handle(.surfaced(mail)), [.coverAndHide(mail), .prompt(id: 1, app: mail)])
    }

    func testLateNoticeLeavesUnlockedAndUnprotectedAppsAlone() {
        var e = unlockedMail()
        XCTAssertEqual(e.handle(.surfacedAndGone(mail)), [])
        XCTAssertEqual(e.handle(.surfacedAndGone(notes)), [])
    }

    func testLateNoticeDoesNotTakeDownAPromptAlreadyShowing() {
        var e = hiddenMail()
        _ = e.handle(.surfaced(mail))
        XCTAssertEqual(e.handle(.surfacedAndGone(mail)), [.hide(mail)])
        XCTAssertEqual(e.handle(.authFinished(promptID: 1, success: true)), [.show(mail)])
    }
}

import XCTest
@testable import LatchCore

final class FrozenRecordTests: XCTestCase {
    let mail = AppRef(bundleID: "com.apple.mail", pid: 100, name: "Mail")
    let notes = AppRef(bundleID: "com.apple.Notes", pid: 300, name: "Notes")
    var dir: URL!
    var file: URL { dir.appendingPathComponent("Latch/frozen.json") }

    override func setUp() {
        dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    }

    override func tearDown() { try? FileManager.default.removeItem(at: dir) }

    func testWriteThenRecoverRoundTrips() throws {
        try FrozenRecord(fileURL: file).write([mail, notes])
        let ids = [mail.pid: mail.bundleID, notes.pid: notes.bundleID]
        XCTAssertEqual(FrozenRecord(fileURL: file).recover { ids[$0] }, [mail, notes])
    }

    func testRecoverySkipsPidWhoseBundleIDChanged() throws {
        let record = FrozenRecord(fileURL: file)
        try record.write([mail, notes])
        XCTAssertEqual(record.recover { $0 == self.mail.pid ? "com.example.other" : self.notes.bundleID }, [notes])
    }

    func testRecoverySkipsDeadPid() throws {
        let record = FrozenRecord(fileURL: file)
        try record.write([mail, notes])
        XCTAssertEqual(record.recover { $0 == self.mail.pid ? self.mail.bundleID : nil }, [mail])
    }

    func testRecoverWithMissingOrCorruptFileReturnsEmpty() throws {
        let record = FrozenRecord(fileURL: file)
        XCTAssertEqual(record.recover { _ in self.mail.bundleID }, [])
        try record.write([mail])
        XCTAssertEqual(record.recover { _ in self.mail.bundleID }, [mail])
        try Data("not json".utf8).write(to: file)
        XCTAssertEqual(record.recover { _ in self.mail.bundleID }, [])
    }
}

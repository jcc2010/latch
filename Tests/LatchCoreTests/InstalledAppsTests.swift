import XCTest
@testable import LatchCore

final class InstalledAppsTests: XCTestCase {
    var root: URL!

    override func setUpWithError() throws {
        root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    }

    override func tearDown() { try? FileManager.default.removeItem(at: root) }

    func makeApp(_ path: String, id: String?) throws {
        let contents = root.appendingPathComponent(path).appendingPathComponent("Contents")
        try FileManager.default.createDirectory(at: contents, withIntermediateDirectories: true)
        var plist: [String: Any] = ["CFBundlePackageType": "APPL"]
        plist["CFBundleIdentifier"] = id
        try PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0)
            .write(to: contents.appendingPathComponent("Info.plist"))
    }

    func testScanFindsAppsSortedAndDeduplicated() throws {
        try makeApp("zebra.app", id: "test.zebra")
        try makeApp("Utilities/Apple.app", id: "test.apple")
        try makeApp("Utilities/zebra copy.app", id: "test.zebra")
        let found = InstalledApps.scan(roots: [root])
        XCTAssertEqual(found.map(\.id), ["test.apple", "test.zebra"])
        XCTAssertEqual(found.map(\.name), ["Apple", "zebra"])
    }

    func testScanIgnoresBundlesWithNoBundleID() throws {
        try makeApp("Nameless.app", id: nil)
        try makeApp("Good.app", id: "test.good")
        XCTAssertEqual(InstalledApps.scan(roots: [root]).map(\.id), ["test.good"])
    }

    func testScanLeavesOutExcludedAndSurvivesMissingFolder() throws {
        try makeApp("Latch.app", id: "com.wyome.latch")
        try makeApp("Good.app", id: "test.good")
        let missing = root.appendingPathComponent("nope")
        XCTAssertEqual(InstalledApps.scan(roots: [missing, root], excluding: ["com.wyome.latch"]).map(\.id), ["test.good"])
    }
}

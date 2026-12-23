import Foundation

/// The apps Latch has frozen, on disk, so that none stays frozen if Latch dies.
public struct FrozenRecord {
    private let fileURL: URL

    public init(fileURL: URL) {
        self.fileURL = fileURL
    }

    public func write(_ apps: [AppRef]) throws {
        try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(apps).write(to: fileURL, options: .atomic)
    }

    /// Only the entries whose process is still the app that was recorded: a pid can be reused.
    public func recover(currentBundleID: (pid_t) -> String?) -> [AppRef] {
        guard let data = try? Data(contentsOf: fileURL),
              let apps = try? JSONDecoder().decode([AppRef].self, from: data) else { return [] }
        return apps.filter { currentBundleID($0.pid) == $0.bundleID }
    }
}

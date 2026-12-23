import Foundation

public struct InstalledApp: Identifiable, Hashable, Sendable {
    /// The bundle identifier.
    public let id: String
    public let name: String
    public let url: URL

    public init(id: String, name: String, url: URL) {
        self.id = id
        self.name = name
        self.url = url
    }
}

public enum InstalledApps {
    /// Apps directly in each root and one folder down, by name, one per bundle identifier.
    public static func scan(roots: [URL], excluding: Set<String> = []) -> [InstalledApp] {
        var seen = excluding
        var found: [InstalledApp] = []
        for url in roots.flatMap(apps(in:)) {
            guard let id = Bundle(url: url)?.bundleIdentifier, seen.insert(id).inserted else { continue }
            found.append(InstalledApp(id: id, name: url.deletingPathExtension().lastPathComponent, url: url))
        }
        return found.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    private static func apps(in root: URL) -> [URL] {
        let top = children(of: root)
        let nested = top.filter { $0.pathExtension != "app" && $0.hasDirectoryPath }.flatMap(children(of:))
        return (top + nested).filter { $0.pathExtension == "app" }
    }

    private static func children(of folder: URL) -> [URL] {
        (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil, options: .skipsHiddenFiles)) ?? []
    }
}

import AppKit
import LatchCore
import SwiftUI
import UniformTypeIdentifiers

@MainActor
@Observable
final class SettingsModel {
    private let coordinator: Coordinator
    let isFirstRun: Bool
    private(set) var apps: [InstalledApp]
    private(set) var protected: Set<String>
    var idleMinutes: Int { didSet { coordinator.settings.idleMinutes = idleMinutes } }
    var startAtLogin: Bool { didSet { coordinator.settings.startAtLogin = startAtLogin } }

    init(coordinator: Coordinator) {
        self.coordinator = coordinator
        let settings = coordinator.settings
        isFirstRun = !settings.hasCompletedFirstRun
        protected = settings.protectedBundleIDs
        idleMinutes = settings.idleMinutes
        startAtLogin = settings.startAtLogin
        let folders = ["/Applications", "/System/Applications", NSHomeDirectory() + "/Applications"]
        apps = InstalledApps.scan(roots: folders.map { URL(fileURLWithPath: $0) },
                                  excluding: [Bundle.main.bundleIdentifier ?? "com.wyome.latch"])
        // Protected apps that live somewhere else, or are no longer installed, still need a row.
        for id in settings.protectedBundleIDs.sorted() where !apps.contains(where: { $0.id == id }) {
            let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: id)
            add(InstalledApp(id: id, name: url?.deletingPathExtension().lastPathComponent ?? id,
                             url: url ?? URL(fileURLWithPath: "/")))
        }
    }

    func setProtected(_ id: String, _ on: Bool) {
        if on { protected.insert(id) } else { protected.remove(id) }
        coordinator.setProtected(protected)
    }

    /// False if the chosen file has no bundle identifier, so cannot be protected.
    func addOther(_ url: URL) -> Bool {
        guard let id = Bundle(url: url)?.bundleIdentifier, id != Bundle.main.bundleIdentifier else { return false }
        if !apps.contains(where: { $0.id == id }) {
            add(InstalledApp(id: id, name: url.deletingPathExtension().lastPathComponent, url: url))
        }
        setProtected(id, true)
        return true
    }

    private func add(_ app: InstalledApp) {
        apps.append(app)
        apps.sort { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }
}

struct SettingsView: View {
    @State var model: SettingsModel
    @State private var search = ""
    @State private var choosing = false
    @State private var refused = false

    private var shown: [InstalledApp] {
        search.isEmpty ? model.apps : model.apps.filter { $0.name.localizedStandardContains(search) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if model.isFirstRun {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Banners from a locked app still show previews. To stop that: System Settings → Notifications → Show previews → Never.")
                    Text("Consider protecting Terminal and Activity Monitor: they are the ways to stop Latch.")
                }
                .fixedSize(horizontal: false, vertical: true)
                .foregroundStyle(.secondary)
            }

            Text("Ask for Touch ID before opening:").font(.headline)
            TextField("Search apps", text: $search).textFieldStyle(.roundedBorder)
            List(shown) { app in
                Toggle(isOn: Binding(get: { model.protected.contains(app.id) },
                                     set: { model.setProtected(app.id, $0) })) {
                    HStack {
                        Image(nsImage: NSWorkspace.shared.icon(forFile: app.url.path))
                            .resizable().frame(width: 20, height: 20)
                        Text(app.name)
                    }
                }
            }
            .frame(minHeight: 260)
            Button("Add Other…") { choosing = true }

            Divider()
            Stepper(value: $model.idleMinutes, in: LatchSettings.idleRange) {
                Text("Lock again after \(model.idleMinutes) minutes without input (0 = never)")
            }
            Toggle("Start at login", isOn: $model.startAtLogin)
        }
        .padding(20)
        .frame(minWidth: 440, minHeight: 520)
        .fileImporter(isPresented: $choosing, allowedContentTypes: [.application]) { result in
            if case .success(let url) = result { refused = !model.addOther(url) }
        }
        .alert("Latch can't protect that app", isPresented: $refused) {} message: {
            Text("It has no bundle identifier, so Latch could not recognise it when it opens.")
        }
    }
}

import Foundation
import Combine
import AppKit

struct LaunchItem: Identifiable, Codable, Equatable {
    let id: UUID
    var path: String

    init(id: UUID = UUID(), path: String) {
        self.id = id
        self.path = path
    }

    var displayName: String {
        (path as NSString).lastPathComponent.replacingOccurrences(of: ".app", with: "")
    }

    var url: URL { URL(fileURLWithPath: path) }
}

/// Backs the Dashboard module — a small pinned launcher for apps, folders,
/// and (via ShortcutsRunner, already used by Quick Actions) shortcuts.
final class AppLauncherManager: ObservableObject {
    @Published var items: [LaunchItem] = [] {
        didSet { persist() }
    }

    private let key = "dashboardLaunchItems"

    init() {
        if let data = UserDefaults.standard.data(forKey: key),
           let decoded = try? JSONDecoder().decode([LaunchItem].self, from: data) {
            items = decoded
        }
    }

    func addItem(path: String) {
        guard !items.contains(where: { $0.path == path }) else { return }
        items.append(LaunchItem(path: path))
    }

    func remove(_ item: LaunchItem) {
        items.removeAll { $0.id == item.id }
    }

    func open(_ item: LaunchItem) {
        NSWorkspace.shared.open(item.url)
    }

    private func persist() {
        guard let data = try? JSONEncoder().encode(items) else { return }
        UserDefaults.standard.set(data, forKey: key)
    }
}

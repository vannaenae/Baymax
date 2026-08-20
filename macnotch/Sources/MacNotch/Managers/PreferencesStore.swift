import Foundation
import Combine

enum ModuleID: String, CaseIterable, Codable {
    case nowPlaying
    case fileShelf
    case clock
    case battery
    case quickActions
    case clipboard

    var displayName: String {
        switch self {
        case .nowPlaying: return "Now Playing"
        case .fileShelf: return "File Shelf"
        case .clock: return "Clock"
        case .battery: return "Battery"
        case .quickActions: return "Quick Actions"
        case .clipboard: return "Clipboard History"
        }
    }
}

/// All user-configurable settings, backed by UserDefaults. Everything here
/// stays on-device — MacNotch has no network access and no analytics.
final class PreferencesStore: ObservableObject {
    @Published var enabledModules: Set<ModuleID> {
        didSet { UserDefaults.standard.set(enabledModules.map(\.rawValue), forKey: Keys.modules) }
    }

    @Published var launchAtLogin: Bool {
        didSet {
            UserDefaults.standard.set(launchAtLogin, forKey: Keys.launchAtLogin)
            LoginItemManager.shared.setEnabled(launchAtLogin)
        }
    }

    @Published var expandOnHover: Bool {
        didSet { UserDefaults.standard.set(expandOnHover, forKey: Keys.expandOnHover) }
    }

    @Published var hoverDelay: Double {
        didSet { UserDefaults.standard.set(hoverDelay, forKey: Keys.hoverDelay) }
    }

    @Published var shelfAutoClearMinutes: Int {
        didSet { UserDefaults.standard.set(shelfAutoClearMinutes, forKey: Keys.shelfAutoClear) }
    }

    @Published var pinnedShortcuts: [String] {
        didSet { UserDefaults.standard.set(pinnedShortcuts, forKey: Keys.pinnedShortcuts) }
    }

    @Published var showOnAllDisplays: Bool {
        didSet { UserDefaults.standard.set(showOnAllDisplays, forKey: Keys.showOnAllDisplays) }
    }

    private enum Keys {
        static let modules = "enabledModules"
        static let launchAtLogin = "launchAtLogin"
        static let expandOnHover = "expandOnHover"
        static let hoverDelay = "hoverDelay"
        static let shelfAutoClear = "shelfAutoClearMinutes"
        static let pinnedShortcuts = "pinnedShortcuts"
        static let showOnAllDisplays = "showOnAllDisplays"
    }

    init() {
        let defaults = UserDefaults.standard
        if let raw = defaults.array(forKey: Keys.modules) as? [String] {
            enabledModules = Set(raw.compactMap(ModuleID.init(rawValue:)))
        } else {
            enabledModules = Set(ModuleID.allCases)
        }
        launchAtLogin = defaults.bool(forKey: Keys.launchAtLogin)
        expandOnHover = defaults.object(forKey: Keys.expandOnHover) as? Bool ?? true
        hoverDelay = defaults.object(forKey: Keys.hoverDelay) as? Double ?? 0.15
        shelfAutoClearMinutes = defaults.object(forKey: Keys.shelfAutoClear) as? Int ?? 0
        pinnedShortcuts = defaults.stringArray(forKey: Keys.pinnedShortcuts) ?? []
        showOnAllDisplays = defaults.bool(forKey: Keys.showOnAllDisplays)
    }

    func isEnabled(_ module: ModuleID) -> Bool { enabledModules.contains(module) }

    func toggle(_ module: ModuleID) {
        if enabledModules.contains(module) {
            enabledModules.remove(module)
        } else {
            enabledModules.insert(module)
        }
    }
}

import Foundation
import Combine

/// Global app settings that apply regardless of which profile is active.
/// Per-module enablement/ordering lives in `Profile`/`ProfileManager`
/// instead, since that's now a per-profile concern.
final class PreferencesStore: ObservableObject {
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

    /// Absolute path to a JSON status file that external tooling (e.g. a
    /// Claude Code / Cursor hook script) writes to, watched by
    /// AICodingSessionManager. See its doc comment for the file format.
    @Published var aiSessionStatusFilePath: String {
        didSet { UserDefaults.standard.set(aiSessionStatusFilePath, forKey: Keys.aiSessionStatusFilePath) }
    }

    /// Global hotkey to summon the expanded notch without hovering, stored
    /// as a Carbon key code + modifier flags pair. 0 key code = unset.
    @Published var summonHotKeyCode: UInt32 {
        didSet { UserDefaults.standard.set(summonHotKeyCode, forKey: Keys.hotKeyCode) }
    }
    @Published var summonHotKeyModifiers: UInt32 {
        didSet { UserDefaults.standard.set(summonHotKeyModifiers, forKey: Keys.hotKeyModifiers) }
    }

    private enum Keys {
        static let launchAtLogin = "launchAtLogin"
        static let expandOnHover = "expandOnHover"
        static let hoverDelay = "hoverDelay"
        static let shelfAutoClear = "shelfAutoClearMinutes"
        static let pinnedShortcuts = "pinnedShortcuts"
        static let showOnAllDisplays = "showOnAllDisplays"
        static let aiSessionStatusFilePath = "aiSessionStatusFilePath"
        static let hotKeyCode = "summonHotKeyCode"
        static let hotKeyModifiers = "summonHotKeyModifiers"
    }

    init() {
        let defaults = UserDefaults.standard
        launchAtLogin = defaults.bool(forKey: Keys.launchAtLogin)
        expandOnHover = defaults.object(forKey: Keys.expandOnHover) as? Bool ?? true
        hoverDelay = defaults.object(forKey: Keys.hoverDelay) as? Double ?? 0.15
        shelfAutoClearMinutes = defaults.object(forKey: Keys.shelfAutoClear) as? Int ?? 0
        pinnedShortcuts = defaults.stringArray(forKey: Keys.pinnedShortcuts) ?? []
        showOnAllDisplays = defaults.bool(forKey: Keys.showOnAllDisplays)
        aiSessionStatusFilePath = defaults.string(forKey: Keys.aiSessionStatusFilePath)
            ?? ("~/.macnotch/ai-session.json" as NSString).expandingTildeInPath
        summonHotKeyCode = UInt32(defaults.integer(forKey: Keys.hotKeyCode))
        summonHotKeyModifiers = UInt32(defaults.integer(forKey: Keys.hotKeyModifiers))
    }
}

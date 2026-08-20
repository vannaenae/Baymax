import Foundation
import Combine

/// Owns the list of profiles, which one is active, persistence, and the
/// time-based auto-switch check. Manual selection (from the menu bar or
/// dashboard) always wins until the schedule next changes what "should" be
/// active.
final class ProfileManager: ObservableObject {
    @Published private(set) var profiles: [Profile]
    @Published var activeProfileID: UUID {
        didSet { UserDefaults.standard.set(activeProfileID.uuidString, forKey: Keys.activeID) }
    }

    private enum Keys {
        static let profiles = "profiles.v1"
        static let activeID = "activeProfileID.v1"
    }

    private var autoSwitchTimer: Timer?
    private var manualOverrideUntilNextTick = false

    var activeProfile: Profile {
        profiles.first { $0.id == activeProfileID } ?? profiles[0]
    }

    init() {
        if let data = UserDefaults.standard.data(forKey: Keys.profiles),
           let decoded = try? JSONDecoder().decode([Profile].self, from: data),
           !decoded.isEmpty {
            profiles = decoded
        } else {
            profiles = [Profile(name: "Default")]
        }

        if let idString = UserDefaults.standard.string(forKey: Keys.activeID),
           let id = UUID(uuidString: idString),
           profiles.contains(where: { $0.id == id }) {
            activeProfileID = id
        } else {
            activeProfileID = profiles[0].id
        }
    }

    func start() {
        checkAutoSwitch()
        autoSwitchTimer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
            self?.checkAutoSwitch()
        }
    }

    func stop() {
        autoSwitchTimer?.invalidate()
        autoSwitchTimer = nil
    }

    /// If exactly one profile's schedule matches right now and it isn't
    /// already active, switch to it. Manual switches always take effect
    /// immediately regardless of schedule.
    private func checkAutoSwitch() {
        let now = Date()
        guard let scheduled = profiles.first(where: { $0.isActive(at: now) }) else { return }
        guard scheduled.id != activeProfileID else { return }
        activeProfileID = scheduled.id
    }

    func activate(_ id: UUID) {
        guard profiles.contains(where: { $0.id == id }) else { return }
        activeProfileID = id
    }

    func addProfile(named name: String) {
        let profile = Profile(name: name, enabledModules: [])
        profiles.append(profile)
        persist()
    }

    func delete(_ id: UUID) {
        guard profiles.count > 1 else { return }
        profiles.removeAll { $0.id == id }
        if activeProfileID == id {
            activeProfileID = profiles[0].id
        }
        persist()
    }

    func update(_ profile: Profile) {
        guard let index = profiles.firstIndex(where: { $0.id == profile.id }) else { return }
        profiles[index] = profile
        persist()
    }

    func toggleModule(_ module: ModuleKind, in profileID: UUID) {
        guard let index = profiles.firstIndex(where: { $0.id == profileID }) else { return }
        if profiles[index].enabledModules.contains(module) {
            profiles[index].enabledModules.remove(module)
        } else {
            profiles[index].enabledModules.insert(module)
        }
        persist()
    }

    private func persist() {
        guard let data = try? JSONEncoder().encode(profiles) else { return }
        UserDefaults.standard.set(data, forKey: Keys.profiles)
    }
}

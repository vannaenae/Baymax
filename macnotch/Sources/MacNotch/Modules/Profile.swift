import Foundation

/// A named, switchable configuration of which modules are shown, in what
/// order, and (optionally) which one opens by default. Profiles can also
/// auto-activate on a schedule — e.g. a "Work" profile on weekday mornings,
/// a "Focus" profile with only Pomodoro + Do Not Disturb-adjacent modules
/// in the afternoon.
struct Profile: Identifiable, Codable, Equatable {
    var id: UUID
    var name: String
    var enabledModules: Set<ModuleKind>
    var moduleOrder: [ModuleKind]
    var defaultModule: ModuleKind?

    /// Minutes since midnight, local time. Both nil = never auto-activates.
    var autoActivateStartMinute: Int?
    var autoActivateEndMinute: Int?
    /// 1 = Sunday ... 7 = Saturday, matching Calendar.current weekday.
    var autoActivateWeekdays: Set<Int>

    init(
        id: UUID = UUID(),
        name: String,
        enabledModules: Set<ModuleKind> = ModuleKind.defaultEnabled,
        moduleOrder: [ModuleKind]? = nil,
        defaultModule: ModuleKind? = nil,
        autoActivateStartMinute: Int? = nil,
        autoActivateEndMinute: Int? = nil,
        autoActivateWeekdays: Set<Int> = []
    ) {
        self.id = id
        self.name = name
        self.enabledModules = enabledModules
        self.moduleOrder = moduleOrder ?? ModuleKind.allCases
        self.defaultModule = defaultModule
        self.autoActivateStartMinute = autoActivateStartMinute
        self.autoActivateEndMinute = autoActivateEndMinute
        self.autoActivateWeekdays = autoActivateWeekdays
    }

    var orderedEnabledModules: [ModuleKind] {
        moduleOrder.filter { enabledModules.contains($0) }
    }

    func isActive(at date: Date, calendar: Calendar = .current) -> Bool {
        guard let start = autoActivateStartMinute, let end = autoActivateEndMinute else { return false }
        guard !autoActivateWeekdays.isEmpty else { return false }

        let weekday = calendar.component(.weekday, from: date)
        guard autoActivateWeekdays.contains(weekday) else { return false }

        let components = calendar.dateComponents([.hour, .minute], from: date)
        let minuteOfDay = (components.hour ?? 0) * 60 + (components.minute ?? 0)

        if start <= end {
            return minuteOfDay >= start && minuteOfDay < end
        } else {
            // Wraps past midnight, e.g. 22:00 - 06:00.
            return minuteOfDay >= start || minuteOfDay < end
        }
    }
}

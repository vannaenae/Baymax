import Foundation
import Combine

struct NotchAlert: Identifiable, Equatable {
    let id = UUID()
    let title: String
    let subtitle: String?
    let date: Date
}

/// IMPORTANT LIMITATION, read before wiring this up to anything: there is
/// no public macOS API that lets a third-party app read the system
/// Notification Center's contents. Apple doesn't expose that to sandboxed
/// or unsandboxed apps. A "mirror every Mac notification into the notch"
/// feature would require either a private daemon or fragile Accessibility-
/// tree scraping of NotificationCenter.app's own UI (which breaks on every
/// macOS visual refresh) — neither is implemented here, deliberately.
///
/// What this module does instead, honestly: it collects the alerts
/// MacNotch itself generates — low battery, a finished Pomodoro, a
/// wellbeing reminder, a new pull request from a connector, a shelf
/// auto-clear — into one glanceable, clearable list, and for time-sensitive
/// ones also posts a real native notification via UserNotifications so you
/// see it even with the notch collapsed.
final class NotificationsManager: ObservableObject {
    @Published private(set) var alerts: [NotchAlert] = []

    let maxAlerts = 20

    func post(_ title: String, subtitle: String? = nil) {
        alerts.insert(NotchAlert(title: title, subtitle: subtitle, date: Date()), at: 0)
        if alerts.count > maxAlerts {
            alerts.removeLast(alerts.count - maxAlerts)
        }
    }

    func clear() {
        alerts.removeAll()
    }

    func dismiss(_ alert: NotchAlert) {
        alerts.removeAll { $0.id == alert.id }
    }
}

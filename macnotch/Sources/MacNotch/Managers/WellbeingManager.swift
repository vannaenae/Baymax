import Foundation
import Combine
import UserNotifications

/// Four small, independent wellbeing timers, each togglable on its own:
/// water intake reminders, movement breaks, a guided breathing exercise,
/// and 20-20-20 eye breaks (every 20 minutes, look at something 20 feet
/// away for 20 seconds). All purely local timers — nothing tracked leaves
/// the device.
final class WellbeingManager: ObservableObject {
    @Published var waterEnabled = false
    @Published var waterIntervalMinutes = 60
    @Published var waterGlassesToday = 0

    @Published var movementEnabled = false
    @Published var movementIntervalMinutes = 50

    @Published var eyeBreakEnabled = false
    @Published var eyeBreakIntervalMinutes = 20

    @Published var isBreathing = false
    @Published var breathingPhase: String = "Inhale"

    /// Fired whenever a timer completes, so the Notifications module can
    /// surface an in-notch alert alongside the native banner.
    var onReminder: ((String) -> Void)?

    private var waterTimer: Timer?
    private var movementTimer: Timer?
    private var eyeBreakTimer: Timer?
    private var breathingTimer: Timer?

    func start() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
        restartTimersFromCurrentSettings()
    }

    func stop() {
        [waterTimer, movementTimer, eyeBreakTimer, breathingTimer].forEach { $0?.invalidate() }
    }

    func restartTimersFromCurrentSettings() {
        waterTimer?.invalidate()
        if waterEnabled {
            waterTimer = Timer.scheduledTimer(withTimeInterval: TimeInterval(waterIntervalMinutes * 60), repeats: true) { [weak self] _ in
                self?.fire(title: "Time to hydrate", body: "Grab a glass of water.")
            }
        }

        movementTimer?.invalidate()
        if movementEnabled {
            movementTimer = Timer.scheduledTimer(withTimeInterval: TimeInterval(movementIntervalMinutes * 60), repeats: true) { [weak self] _ in
                self?.fire(title: "Movement break", body: "Stand up and stretch for a minute.")
            }
        }

        eyeBreakTimer?.invalidate()
        if eyeBreakEnabled {
            eyeBreakTimer = Timer.scheduledTimer(withTimeInterval: TimeInterval(eyeBreakIntervalMinutes * 60), repeats: true) { [weak self] _ in
                self?.fire(title: "20-20-20 eye break", body: "Look at something 20 feet away for 20 seconds.")
            }
        }
    }

    func logWaterGlass() {
        waterGlassesToday += 1
    }

    func startBreathingExercise(cycles: Int = 4) {
        guard !isBreathing else { return }
        isBreathing = true
        var remainingCycles = cycles
        var phaseIndex = 0
        let phases: [(String, TimeInterval)] = [("Inhale", 4), ("Hold", 4), ("Exhale", 6)]

        func advance() {
            guard remainingCycles > 0 else {
                isBreathing = false
                breathingTimer?.invalidate()
                return
            }
            let (label, duration) = phases[phaseIndex]
            breathingPhase = label
            breathingTimer = Timer.scheduledTimer(withTimeInterval: duration, repeats: false) { _ in
                phaseIndex += 1
                if phaseIndex >= phases.count {
                    phaseIndex = 0
                    remainingCycles -= 1
                }
                advance()
            }
        }
        advance()
    }

    func stopBreathingExercise() {
        breathingTimer?.invalidate()
        isBreathing = false
    }

    private func fire(title: String, body: String) {
        onReminder?(title)
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request)
    }
}

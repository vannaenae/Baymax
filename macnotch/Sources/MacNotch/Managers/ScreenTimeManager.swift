import Foundation
import Combine
import CoreGraphics

/// NOTE ON SCOPE: Apple does not expose per-app Screen Time usage to
/// ordinary third-party apps. That data (what DeviceActivity/FamilyControls
/// report) is gated behind an entitlement Apple grants specifically to
/// parental-control-class apps through a manual review process — not
/// something available to a general utility like this one. Rather than
/// fake per-app numbers, this module honestly tracks something MacNotch
/// *can* measure directly: how long the Mac has been actively used
/// (mouse/keyboard activity within the last two minutes) today. It's a
/// lightweight self-awareness signal, not a Screen Time replacement — the
/// README says so too.
final class ScreenTimeManager: ObservableObject {
    @Published var activeSecondsToday: Int = 0

    private var timer: Timer?
    private var lastTick = Date()
    private var trackedDay = Calendar.current.startOfDay(for: Date())

    func start() {
        lastTick = Date()
        timer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
            self?.tick()
        }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    private func tick() {
        let now = Date()
        let today = Calendar.current.startOfDay(for: now)
        if today != trackedDay {
            trackedDay = today
            activeSecondsToday = 0
        }

        let idleSeconds = min(
            CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: .mouseMoved),
            CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: .keyDown)
        )
        let elapsed = now.timeIntervalSince(lastTick)
        if idleSeconds < 120 {
            activeSecondsToday += Int(elapsed)
        }
        lastTick = now
    }

    var formattedActiveTime: String {
        let hours = activeSecondsToday / 3600
        let minutes = (activeSecondsToday % 3600) / 60
        return hours > 0 ? "\(hours)h \(minutes)m" : "\(minutes)m"
    }
}

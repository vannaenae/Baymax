import Foundation
import Combine
import IOKit.ps

/// Reads live battery state via the public IOPowerSources API (IOKit).
/// No private frameworks, no entitlements needed.
final class BatteryManager: ObservableObject {
    @Published var hasBattery: Bool = false
    @Published var percentage: Int = 100
    @Published var isCharging: Bool = false
    @Published var isPluggedIn: Bool = false
    @Published var timeRemainingMinutes: Int?

    private var timer: Timer?

    func start() {
        refresh()
        timer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
            self?.refresh()
        }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    func refresh() {
        guard
            let snapshot = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
            let sources = IOPSCopyPowerSourcesList(snapshot)?.takeRetainedValue() as? [CFTypeRef],
            let source = sources.first,
            let description = IOPSGetPowerSourceDescription(snapshot, source)?.takeUnretainedValue() as? [String: Any]
        else {
            hasBattery = false
            return
        }

        hasBattery = true
        percentage = description[kIOPSCurrentCapacityKey] as? Int ?? percentage
        isPluggedIn = (description[kIOPSPowerSourceStateKey] as? String) == kIOPSACPowerValue
        isCharging = description[kIOPSIsChargingKey] as? Bool ?? false

        if let minutes = description[kIOPSTimeToEmptyKey] as? Int, minutes >= 0 {
            timeRemainingMinutes = minutes
        } else if let minutes = description[kIOPSTimeToFullChargeKey] as? Int, minutes >= 0 {
            timeRemainingMinutes = minutes
        } else {
            timeRemainingMinutes = nil
        }
    }
}

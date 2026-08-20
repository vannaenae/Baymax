import SwiftUI

struct BatteryModuleView: View {
    @ObservedObject var manager: BatteryManager

    var body: some View {
        if manager.hasBattery {
            HStack(spacing: 4) {
                Image(systemName: iconName)
                    .foregroundStyle(isLow ? .red : .white)
                Text("\(manager.percentage)%")
                    .font(.system(size: 11, weight: .medium))
            }
        }
    }

    private var isLow: Bool { manager.percentage <= 20 && !manager.isCharging }

    private var iconName: String {
        if manager.isCharging { return "battery.100.bolt" }
        switch manager.percentage {
        case 0..<20: return "battery.0"
        case 20..<50: return "battery.25"
        case 50..<80: return "battery.50"
        case 80..<100: return "battery.75"
        default: return "battery.100"
        }
    }
}

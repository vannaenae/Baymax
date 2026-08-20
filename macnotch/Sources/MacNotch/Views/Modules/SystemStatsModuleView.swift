import SwiftUI

struct SystemStatsModuleView: View {
    @ObservedObject var manager: SystemStatsManager

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("System Stats", systemImage: "gauge")
                .font(.system(size: 11, weight: .semibold))

            stat("CPU", "\(Int(manager.snapshot.cpuUsagePercent))%", fraction: manager.snapshot.cpuUsagePercent / 100)
            stat(
                "Memory",
                "\(String(format: "%.1f", manager.snapshot.memoryUsedGB)) / \(String(format: "%.0f", manager.snapshot.memoryTotalGB)) GB",
                fraction: manager.snapshot.memoryTotalGB > 0 ? manager.snapshot.memoryUsedGB / manager.snapshot.memoryTotalGB : 0
            )
            stat(
                "Storage",
                "\(String(format: "%.0f", manager.snapshot.storageTotalGB - manager.snapshot.storageFreeGB)) / \(String(format: "%.0f", manager.snapshot.storageTotalGB)) GB",
                fraction: manager.snapshot.storageTotalGB > 0 ? (manager.snapshot.storageTotalGB - manager.snapshot.storageFreeGB) / manager.snapshot.storageTotalGB : 0
            )
        }
    }

    private func stat(_ label: String, _ value: String, fraction: Double) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                Text(label).font(.system(size: 10))
                Spacer()
                Text(value).font(.system(size: 10)).foregroundStyle(.white.opacity(0.6))
            }
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.1))
                    Capsule().fill(Color.white.opacity(0.7))
                        .frame(width: geometry.size.width * max(0, min(1, fraction)))
                }
            }
            .frame(height: 5)
        }
    }
}

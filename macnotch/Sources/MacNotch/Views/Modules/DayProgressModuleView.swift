import SwiftUI

struct DayProgressModuleView: View {
    @ObservedObject var manager: DayProgressManager

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Day Progress", systemImage: "chart.bar.xaxis")
                .font(.system(size: 11, weight: .semibold))

            bar(label: "Today", fraction: manager.dayFraction)
            bar(label: "This Week", fraction: manager.weekFraction)
            bar(label: "This Year", fraction: manager.yearFraction)
        }
    }

    private func bar(label: String, fraction: Double) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                Text(label).font(.system(size: 10))
                Spacer()
                Text("\(Int(fraction * 100))%").font(.system(size: 10)).foregroundStyle(.white.opacity(0.6))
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

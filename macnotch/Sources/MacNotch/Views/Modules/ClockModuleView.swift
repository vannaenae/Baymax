import SwiftUI

struct ClockModuleView: View {
    @State private var now = Date()
    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack(alignment: .trailing, spacing: 0) {
            Text(now, format: .dateTime.hour().minute())
                .font(.system(size: 14, weight: .semibold, design: .rounded))
            Text(now, format: .dateTime.weekday(.abbreviated).day().month(.abbreviated))
                .font(.system(size: 10))
                .foregroundStyle(.white.opacity(0.6))
        }
        .onReceive(timer) { now = $0 }
    }
}

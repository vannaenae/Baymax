import SwiftUI

struct ScreenTimeModuleView: View {
    @ObservedObject var manager: ScreenTimeManager

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("Screen Time", systemImage: "hourglass")
                .font(.system(size: 11, weight: .semibold))
            Text(manager.formattedActiveTime)
                .font(.system(size: 22, weight: .semibold, design: .rounded))
            Text("Active time today — mouse/keyboard activity, not per-app detail.")
                .font(.system(size: 9))
                .foregroundStyle(.white.opacity(0.4))
        }
    }
}

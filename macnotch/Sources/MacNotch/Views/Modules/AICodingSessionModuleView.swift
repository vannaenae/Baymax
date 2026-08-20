import SwiftUI

struct AICodingSessionModuleView: View {
    @ObservedObject var manager: AICodingSessionManager

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("AI Coding Sessions", systemImage: "cpu")
                .font(.system(size: 11, weight: .semibold))

            if let status = manager.status {
                HStack {
                    Circle().fill(color(for: status.state)).frame(width: 7, height: 7)
                    Text(status.tool).font(.system(size: 11, weight: .medium))
                    Spacer()
                    Text(status.state.replacingOccurrences(of: "_", with: " ")).font(.system(size: 9)).foregroundStyle(.white.opacity(0.6))
                }
                if let summary = status.summary {
                    Text(summary).font(.system(size: 10)).foregroundStyle(.white.opacity(0.7)).lineLimit(2)
                }
                if let prompt = status.pendingPrompt {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(prompt).font(.system(size: 10, weight: .medium))
                        Text("Approve/deny from your terminal — MacNotch shows the prompt but can't inject a response into another app's session.")
                            .font(.system(size: 8))
                            .foregroundStyle(.white.opacity(0.4))
                    }
                    .padding(6)
                    .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(Color.white.opacity(0.08)))
                }
            } else {
                Text("No session status file found. Point a Claude Code/Cursor hook at the path in Settings → AI + Coding to see live status here.")
                    .font(.system(size: 9))
                    .foregroundStyle(.white.opacity(0.4))
            }
        }
    }

    private func color(for state: String) -> Color {
        switch state {
        case "running": return .green
        case "waiting_for_approval": return .yellow
        default: return .gray
        }
    }
}

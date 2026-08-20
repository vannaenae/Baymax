import SwiftUI
import AppKit

struct JiraIssuesModuleView: View {
    @ObservedObject var manager: JiraManager

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Jira Issues", systemImage: "checkmark.seal")
                .font(.system(size: 11, weight: .semibold))

            if !manager.config.enabled {
                Text("Connect Jira in Settings → AI + Coding.")
                    .font(.system(size: 10))
                    .foregroundStyle(.white.opacity(0.5))
            } else if let error = manager.lastError {
                Text(error).font(.system(size: 10)).foregroundStyle(.orange.opacity(0.9))
            } else if manager.issues.isEmpty {
                Text("No matching issues.").font(.system(size: 10)).foregroundStyle(.white.opacity(0.4))
            } else {
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 5) {
                        ForEach(manager.issues) { issue in
                            Button {
                                NSWorkspace.shared.open(issue.url)
                            } label: {
                                HStack {
                                    Text(issue.key).font(.system(size: 9, weight: .semibold)).foregroundStyle(.white.opacity(0.6))
                                    Text(issue.summary).font(.system(size: 10)).lineLimit(1)
                                    Spacer()
                                    Text(issue.status).font(.system(size: 8)).foregroundStyle(.white.opacity(0.4))
                                }
                            }
                            .buttonStyle(.plain)
                            .foregroundStyle(.white.opacity(0.85))
                        }
                    }
                }
                .frame(maxHeight: 130)
            }
        }
    }
}

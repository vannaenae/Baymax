import SwiftUI
import AppKit

struct GitPullRequestsModuleView: View {
    @ObservedObject var manager: GitPullRequestManager

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Pull Requests", systemImage: "arrow.triangle.pull")
                .font(.system(size: 11, weight: .semibold))

            if !manager.config.enabled {
                Text("Connect GitHub, GitLab, or Bitbucket in Settings → AI + Coding.")
                    .font(.system(size: 10))
                    .foregroundStyle(.white.opacity(0.5))
            } else if let error = manager.lastError {
                Text(error).font(.system(size: 10)).foregroundStyle(.orange.opacity(0.9))
            } else if manager.pullRequests.isEmpty {
                Text("No open pull requests.").font(.system(size: 10)).foregroundStyle(.white.opacity(0.4))
            } else {
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 5) {
                        ForEach(manager.pullRequests) { pr in
                            Button {
                                NSWorkspace.shared.open(pr.url)
                            } label: {
                                HStack {
                                    if pr.isDraft {
                                        Text("Draft").font(.system(size: 8)).padding(.horizontal, 4).background(Capsule().fill(Color.white.opacity(0.15)))
                                    }
                                    Text(pr.title).font(.system(size: 10)).lineLimit(1)
                                    Spacer()
                                    Text(pr.source).font(.system(size: 8)).foregroundStyle(.white.opacity(0.4))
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

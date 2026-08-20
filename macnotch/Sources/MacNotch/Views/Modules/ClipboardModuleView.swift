import SwiftUI

struct ClipboardModuleView: View {
    @ObservedObject var manager: ClipboardManager

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Label("Clipboard", systemImage: "doc.on.clipboard")
                    .font(.system(size: 11, weight: .semibold))
                Spacer()
                if !manager.history.isEmpty {
                    Button("Clear") { manager.clear() }
                        .buttonStyle(.plain)
                        .font(.system(size: 10))
                        .foregroundStyle(.white.opacity(0.6))
                }
            }

            if manager.history.isEmpty {
                Text("Nothing copied yet")
                    .font(.system(size: 10))
                    .foregroundStyle(.white.opacity(0.4))
            } else {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(manager.history.prefix(4)) { entry in
                        Button {
                            manager.copy(entry)
                        } label: {
                            Text(entry.text.replacingOccurrences(of: "\n", with: " "))
                                .font(.system(size: 10))
                                .lineLimit(1)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .buttonStyle(.plain)
                        .foregroundStyle(.white.opacity(0.85))
                    }
                }
            }
        }
    }
}

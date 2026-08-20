import SwiftUI

struct QuickNotesModuleView: View {
    @ObservedObject var manager: QuickNotesManager
    @State private var selectedID: UUID?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("Quick Notes", systemImage: "note.text")
                    .font(.system(size: 11, weight: .semibold))
                Spacer()
                Button("New") { manager.addNote() }
                    .font(.system(size: 10))
            }

            if manager.notes.isEmpty {
                Text("No notes yet.")
                    .font(.system(size: 10))
                    .foregroundStyle(.white.opacity(0.4))
            } else if let note = manager.notes.first(where: { $0.id == selectedID }) ?? manager.notes.first {
                editor(for: note)
                if manager.notes.count > 1 {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(manager.notes) { item in
                                Button {
                                    selectedID = item.id
                                } label: {
                                    Text(item.text.isEmpty ? "Untitled" : String(item.text.prefix(12)))
                                        .font(.system(size: 9))
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 3)
                                        .background(Color.white.opacity(item.id == (selectedID ?? manager.notes.first?.id) ? 0.15 : 0.06))
                                        .clipShape(Capsule())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }
        }
    }

    private func editor(for note: QuickNote) -> some View {
        TextEditorBridge(text: Binding(
            get: { note.text },
            set: { manager.update(note, text: $0) }
        ))
        .frame(height: 70)
        .padding(6)
        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Color.white.opacity(0.06)))
        .contextMenu {
            Button("Delete Note", role: .destructive) { manager.delete(note) }
        }
    }
}

/// SwiftUI's TextEditor doesn't support a custom foreground color reliably
/// on macOS in every version, so this thin wrapper keeps text legible on
/// the notch's dark background regardless.
private struct TextEditorBridge: View {
    @Binding var text: String

    var body: some View {
        TextEditor(text: $text)
            .font(.system(size: 11))
            .scrollContentBackground(.hidden)
            .foregroundStyle(.white)
    }
}

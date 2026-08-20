import SwiftUI

struct LLMTranslateModuleView: View {
    @ObservedObject var manager: LLMTranslationManager
    @ObservedObject var clipboard: ClipboardManager
    @State private var input = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Translate", systemImage: "character.bubble")
                .font(.system(size: 11, weight: .semibold))

            TextField("Text to translate", text: $input)
                .textFieldStyle(.plain)
                .font(.system(size: 11))
                .padding(6)
                .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(Color.white.opacity(0.06)))

            HStack {
                Button("From Clipboard") {
                    if let latest = clipboard.history.first { input = latest.text }
                }
                Spacer()
                Text("→ \(manager.config.targetLanguage)").font(.system(size: 9)).foregroundStyle(.white.opacity(0.5))
                Button(manager.isTranslating ? "…" : "Translate") {
                    manager.translate(input)
                }
                .disabled(manager.isTranslating || input.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            .font(.system(size: 10))

            if let result = manager.lastResult {
                Text(result)
                    .font(.system(size: 11))
                    .padding(6)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(Color.white.opacity(0.08)))
            } else if let error = manager.lastError {
                Text(error).font(.system(size: 10)).foregroundStyle(.orange.opacity(0.9))
            }
        }
    }
}

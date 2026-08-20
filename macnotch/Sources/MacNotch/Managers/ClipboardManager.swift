import AppKit
import Combine

struct ClipboardEntry: Identifiable, Equatable {
    let id = UUID()
    let text: String
    let copiedAt: Date
}

/// A short, in-memory-only clipboard history. Nothing is written to disk,
/// so it's cleared whenever MacNotch quits — deliberately, for privacy.
final class ClipboardManager: ObservableObject {
    @Published private(set) var history: [ClipboardEntry] = []

    let maxItems = 25

    private var lastChangeCount = NSPasteboard.general.changeCount
    private var timer: Timer?

    func start() {
        timer = Timer.scheduledTimer(withTimeInterval: 0.6, repeats: true) { [weak self] _ in
            self?.poll()
        }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    private func poll() {
        let pasteboard = NSPasteboard.general
        guard pasteboard.changeCount != lastChangeCount else { return }
        lastChangeCount = pasteboard.changeCount

        guard
            let string = pasteboard.string(forType: .string),
            !string.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        else { return }

        guard history.first?.text != string else { return }

        history.insert(ClipboardEntry(text: string, copiedAt: Date()), at: 0)
        if history.count > maxItems {
            history.removeLast(history.count - maxItems)
        }
    }

    func copy(_ entry: ClipboardEntry) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(entry.text, forType: .string)
        lastChangeCount = pasteboard.changeCount
    }

    func clear() {
        history.removeAll()
    }
}

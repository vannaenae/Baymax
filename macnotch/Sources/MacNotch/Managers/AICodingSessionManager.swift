import Foundation
import Combine

struct AICodingSessionStatus: Codable, Equatable {
    var tool: String              // e.g. "Claude Code", "Cursor Agent"
    var state: String             // e.g. "running", "waiting_for_approval", "idle"
    var summary: String?          // current task, one line
    var pendingPrompt: String?    // text of an allow/deny question, if any
    var updatedAt: Date
}

/// There is no public API or socket that Claude Code, Cursor, or similar
/// CLI coding agents expose for a third-party menu-bar app to hook into
/// directly. So, the same way Quick Actions delegate to user-defined
/// Shortcuts rather than reimplementing OS internals, this module watches a
/// small JSON status file that *you* keep updated from your own tooling —
/// e.g. a Claude Code hook script (or a Cursor extension) that writes the
/// current session state on every turn. Default path is
/// ~/.macnotch/ai-session.json (see PreferencesStore.aiSessionStatusFilePath),
/// configurable in Settings.
///
/// Expected file contents:
/// {
///   "tool": "Claude Code",
///   "state": "waiting_for_approval",
///   "summary": "Refactoring NotchWindowController",
///   "pendingPrompt": "Run `rm -rf build/`?",
///   "updatedAt": "2026-08-20T13:00:00Z"
/// }
final class AICodingSessionManager: ObservableObject {
    @Published var status: AICodingSessionStatus?

    private var pollTimer: Timer?
    private var watchedPath: String = ""

    func start(watching path: String) {
        watchedPath = path
        load()
        pollTimer = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { [weak self] _ in
            self?.load()
        }
    }

    func stop() {
        pollTimer?.invalidate()
        pollTimer = nil
    }

    func updatePath(_ path: String) {
        stop()
        start(watching: path)
    }

    private func load() {
        let url = URL(fileURLWithPath: watchedPath)
        guard let data = try? Data(contentsOf: url) else {
            if status != nil { status = nil }
            return
        }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        guard let decoded = try? decoder.decode(AICodingSessionStatus.self, from: data), decoded != status else { return }
        status = decoded
    }
}

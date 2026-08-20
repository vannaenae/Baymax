import Foundation
import Combine

struct QuickNote: Identifiable, Codable, Equatable {
    let id: UUID
    var text: String
    var updatedAt: Date

    init(id: UUID = UUID(), text: String = "", updatedAt: Date = Date()) {
        self.id = id
        self.text = text
        self.updatedAt = updatedAt
    }
}

/// Simple local scratchpad notes, persisted as JSON in Application Support.
/// Deliberately not synced anywhere — for that, use Notes.app.
final class QuickNotesManager: ObservableObject {
    @Published var notes: [QuickNote] = []

    private let fileURL: URL

    init() {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let folder = base.appendingPathComponent("MacNotch", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        fileURL = folder.appendingPathComponent("quick-notes.json")
        load()
    }

    private func load() {
        guard let data = try? Data(contentsOf: fileURL),
              let decoded = try? JSONDecoder().decode([QuickNote].self, from: data)
        else { return }
        notes = decoded
    }

    func save() {
        guard let data = try? JSONEncoder().encode(notes) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }

    func addNote() {
        notes.insert(QuickNote(), at: 0)
        save()
    }

    func update(_ note: QuickNote, text: String) {
        guard let index = notes.firstIndex(where: { $0.id == note.id }) else { return }
        notes[index].text = text
        notes[index].updatedAt = Date()
        save()
    }

    func delete(_ note: QuickNote) {
        notes.removeAll { $0.id == note.id }
        save()
    }
}

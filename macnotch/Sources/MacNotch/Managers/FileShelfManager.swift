import Foundation
import Combine
import AppKit

struct ShelfItem: Identifiable, Equatable {
    let id = UUID()
    let url: URL
    let addedAt: Date

    var displayName: String { url.lastPathComponent }
}

/// A drag-and-drop "shelf" for temporarily parking files — drag something
/// onto the notch to hold it, drag it back out (or reveal in Finder) later.
/// Files live in Application Support until removed, cleared, or optionally
/// auto-cleared after a configurable idle period. Nothing here ever leaves
/// the machine.
final class FileShelfManager: ObservableObject {
    @Published private(set) var items: [ShelfItem] = []

    var autoClearMinutes: Int = 0

    private let folder: URL
    private var autoClearTimer: Timer?

    init() {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        folder = base.appendingPathComponent("MacNotch/Shelf", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        loadExisting()
    }

    private func loadExisting() {
        let existing = (try? FileManager.default.contentsOfDirectory(
            at: folder,
            includingPropertiesForKeys: [.contentModificationDateKey]
        )) ?? []

        items = existing.map { url in
            let date = (try? url.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate ?? Date()
            return ShelfItem(url: url, addedAt: date)
        }.sorted { $0.addedAt > $1.addedAt }
    }

    func add(urls: [URL]) {
        for source in urls {
            let destination = uniqueDestination(for: source.lastPathComponent)
            let didAccess = source.startAccessingSecurityScopedResource()
            defer { if didAccess { source.stopAccessingSecurityScopedResource() } }
            do {
                try FileManager.default.copyItem(at: source, to: destination)
                items.insert(ShelfItem(url: destination, addedAt: Date()), at: 0)
            } catch {
                NSLog("MacNotch: failed to add file to shelf: \(error.localizedDescription)")
            }
        }
        scheduleAutoClearIfNeeded()
    }

    func remove(_ item: ShelfItem) {
        try? FileManager.default.removeItem(at: item.url)
        items.removeAll { $0.id == item.id }
    }

    func clearAll() {
        for item in items {
            try? FileManager.default.removeItem(at: item.url)
        }
        items.removeAll()
    }

    private func uniqueDestination(for filename: String) -> URL {
        var candidate = folder.appendingPathComponent(filename)
        var counter = 1
        let ext = (filename as NSString).pathExtension
        let base = (filename as NSString).deletingPathExtension
        while FileManager.default.fileExists(atPath: candidate.path) {
            let newName = ext.isEmpty ? "\(base) \(counter)" : "\(base) \(counter).\(ext)"
            candidate = folder.appendingPathComponent(newName)
            counter += 1
        }
        return candidate
    }

    private func scheduleAutoClearIfNeeded() {
        autoClearTimer?.invalidate()
        guard autoClearMinutes > 0 else { return }
        autoClearTimer = Timer.scheduledTimer(withTimeInterval: TimeInterval(autoClearMinutes * 60), repeats: false) { [weak self] _ in
            self?.clearAll()
        }
    }
}

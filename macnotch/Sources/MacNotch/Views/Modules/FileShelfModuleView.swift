import SwiftUI
import AppKit
import UniformTypeIdentifiers

struct FileShelfModuleView: View {
    @ObservedObject var manager: FileShelfManager
    @State private var isTargeted = false

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Label("Shelf", systemImage: "tray.full")
                    .font(.system(size: 11, weight: .semibold))
                Spacer()
                if !manager.items.isEmpty {
                    Button("Clear") { manager.clearAll() }
                        .buttonStyle(.plain)
                        .font(.system(size: 10))
                        .foregroundStyle(.white.opacity(0.6))
                }
            }

            if manager.items.isEmpty {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(style: StrokeStyle(lineWidth: 1, dash: [4]))
                    .foregroundStyle(.white.opacity(0.25))
                    .frame(height: 44)
                    .overlay(
                        Text("Drop files here")
                            .font(.system(size: 10))
                            .foregroundStyle(.white.opacity(0.4))
                    )
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(manager.items) { item in
                            ShelfItemView(item: item) { manager.remove(item) }
                        }
                    }
                }
            }
        }
        .padding(8)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color.white.opacity(isTargeted ? 0.12 : 0.05))
        )
        .onDrop(of: [UTType.fileURL], isTargeted: $isTargeted, perform: handleDrop)
    }

    private func handleDrop(_ providers: [NSItemProvider]) -> Bool {
        var urls: [URL] = []
        let group = DispatchGroup()
        for provider in providers {
            group.enter()
            _ = provider.loadObject(ofClass: URL.self) { url, _ in
                if let url { urls.append(url) }
                group.leave()
            }
        }
        group.notify(queue: .main) {
            if !urls.isEmpty { manager.add(urls: urls) }
        }
        return true
    }
}

private struct ShelfItemView: View {
    let item: ShelfItem
    let onRemove: () -> Void

    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: "doc.fill")
                .font(.system(size: 18))
            Text(item.displayName)
                .font(.system(size: 9))
                .lineLimit(1)
                .frame(width: 52)
        }
        .padding(6)
        .background(Color.white.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .onDrag { NSItemProvider(contentsOf: item.url) ?? NSItemProvider() }
        .contextMenu {
            Button("Reveal in Finder") {
                NSWorkspace.shared.activateFileViewerSelecting([item.url])
            }
            Button("Remove", role: .destructive, action: onRemove)
        }
    }
}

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
                if manager.items.count > 1 {
                    Button("Zip All") {
                        zipShelfItems(manager.items.map(\.url))
                    }
                    .buttonStyle(.plain)
                    .font(.system(size: 10))
                    .foregroundStyle(.white.opacity(0.6))
                }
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
                            ShelfItemView(item: item, onRemove: { manager.remove(item) })
                        }
                    }
                }
            }

            let ejectable = EjectManager.ejectableVolumes()
            if !ejectable.isEmpty {
                Divider().overlay(Color.white.opacity(0.1))
                ForEach(ejectable, id: \.self) { volume in
                    Button {
                        EjectManager.eject(volume)
                    } label: {
                        Label("Eject \(volume.lastPathComponent)", systemImage: "eject.fill")
                            .font(.system(size: 9))
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(.white.opacity(0.6))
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

    private func zipShelfItems(_ urls: [URL]) {
        guard let folder = urls.first?.deletingLastPathComponent() else { return }
        let destination = folder.appendingPathComponent("Shelf-\(Int(Date().timeIntervalSince1970)).zip")
        try? ArchiveManager.zip(urls, to: destination)
        manager.add(urls: [destination])
    }
}

private struct ShelfItemView: View {
    let item: ShelfItem
    let onRemove: () -> Void

    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: iconName)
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
            Button("Open") { NSWorkspace.shared.open(item.url) }
            Button("Open With…") { openWith(item.url) }
            Button("Reveal in Finder") { NSWorkspace.shared.activateFileViewerSelecting([item.url]) }
            Button("AirDrop…") { AirDropManager.share([item.url]) }
            if item.url.pathExtension.lowercased() == "zip" {
                Button("Unzip") {
                    try? ArchiveManager.unzip(item.url, to: item.url.deletingPathExtension())
                }
            } else {
                Button("Zip") {
                    let destination = item.url.deletingPathExtension().appendingPathExtension("zip")
                    try? ArchiveManager.zip([item.url], to: destination)
                }
            }
            if isConvertibleImage(item.url) {
                Button("Convert to PNG") {
                    let destination = item.url.deletingPathExtension().appendingPathExtension("png")
                    try? ImageConversionManager.convert(item.url, to: destination, type: .png)
                }
                Button("Convert to JPEG") {
                    let destination = item.url.deletingPathExtension().appendingPathExtension("jpg")
                    try? ImageConversionManager.convert(item.url, to: destination, type: .jpeg)
                }
            }
            Divider()
            Button("Move to Trash", role: .destructive) {
                try? FileManager.default.trashItem(at: item.url, resultingItemURL: nil)
                onRemove()
            }
            Button("Remove from Shelf", role: .destructive, action: onRemove)
        }
    }

    private var iconName: String {
        let ext = item.url.pathExtension.lowercased()
        if ["png", "jpg", "jpeg", "heic", "gif", "tiff"].contains(ext) { return "photo.fill" }
        if ext == "zip" { return "doc.zipper" }
        return "doc.fill"
    }

    private func isConvertibleImage(_ url: URL) -> Bool {
        ["png", "jpg", "jpeg", "heic", "gif", "tiff", "bmp"].contains(url.pathExtension.lowercased())
    }

    private func openWith(_ url: URL) {
        let panel = NSOpenPanel()
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.allowedContentTypes = [.application]
        panel.prompt = "Open"
        guard panel.runModal() == .OK, let appURL = panel.url else { return }
        NSWorkspace.shared.open([url], withApplicationAt: appURL, configuration: NSWorkspace.OpenConfiguration())
    }
}

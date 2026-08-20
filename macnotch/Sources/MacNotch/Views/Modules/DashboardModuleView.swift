import SwiftUI
import AppKit
import UniformTypeIdentifiers

struct DashboardModuleView: View {
    @ObservedObject var launcher: AppLauncherManager
    @ObservedObject var profiles: ProfileManager
    @State private var isTargeted = false

    private let columns = [GridItem(.adaptive(minimum: 54), spacing: 8)]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            profilePicker

            Label("Launcher", systemImage: "square.grid.3x3.fill")
                .font(.system(size: 11, weight: .semibold))

            if launcher.items.isEmpty {
                dropZone
            } else {
                LazyVGrid(columns: columns, spacing: 8) {
                    ForEach(launcher.items) { item in
                        Button {
                            launcher.open(item)
                        } label: {
                            VStack(spacing: 4) {
                                Image(nsImage: NSWorkspace.shared.icon(forFile: item.path))
                                    .resizable()
                                    .frame(width: 28, height: 28)
                                Text(item.displayName)
                                    .font(.system(size: 8))
                                    .lineLimit(1)
                                    .frame(width: 50)
                            }
                        }
                        .buttonStyle(.plain)
                        .contextMenu {
                            Button("Remove", role: .destructive) { launcher.remove(item) }
                        }
                    }
                }
                .onDrop(of: [UTType.fileURL], isTargeted: $isTargeted, perform: handleDrop)
            }
        }
    }

    private var profilePicker: some View {
        HStack(spacing: 6) {
            Label("Profile", systemImage: "person.crop.rectangle.stack")
                .font(.system(size: 11, weight: .semibold))
            Spacer()
            Menu(profiles.activeProfile.name) {
                ForEach(profiles.profiles) { profile in
                    Button(profile.name) { profiles.activate(profile.id) }
                }
            }
            .font(.system(size: 10))
            .frame(maxWidth: 140)
        }
    }

    private var dropZone: some View {
        RoundedRectangle(cornerRadius: 8, style: .continuous)
            .strokeBorder(style: StrokeStyle(lineWidth: 1, dash: [4]))
            .foregroundStyle(.white.opacity(isTargeted ? 0.5 : 0.25))
            .frame(height: 44)
            .overlay(
                Text("Drag apps or folders here to pin them")
                    .font(.system(size: 10))
                    .foregroundStyle(.white.opacity(0.4))
            )
            .onDrop(of: [UTType.fileURL], isTargeted: $isTargeted, perform: handleDrop)
    }

    private func handleDrop(_ providers: [NSItemProvider]) -> Bool {
        for provider in providers {
            _ = provider.loadObject(ofClass: URL.self) { url, _ in
                guard let url else { return }
                DispatchQueue.main.async { launcher.addItem(path: url.path) }
            }
        }
        return true
    }
}

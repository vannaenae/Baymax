import SwiftUI

struct QuickActionsModuleView: View {
    @ObservedObject var preferences: PreferencesStore
    @State private var volume: Double = 50
    @State private var brightness: Double = Double(BrightnessController.currentBrightness() ?? 0.5) * 100

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Quick Actions", systemImage: "bolt.fill")
                .font(.system(size: 11, weight: .semibold))

            HStack(spacing: 8) {
                QuickActionButton(icon: "circle.lefthalf.filled", title: "Dark Mode") {
                    SystemActions.toggleDarkMode()
                }
                ForEach(preferences.pinnedShortcuts, id: \.self) { name in
                    QuickActionButton(icon: "bolt.horizontal.circle", title: name) {
                        ShortcutsRunner.run(name)
                    }
                }
            }

            HStack(spacing: 6) {
                Image(systemName: "speaker.wave.2.fill").font(.system(size: 10))
                Slider(value: $volume, in: 0...100) { editing in
                    if !editing { SystemActions.setVolume(volume) }
                }
            }
            HStack(spacing: 6) {
                Image(systemName: "sun.max.fill").font(.system(size: 10))
                Slider(value: $brightness, in: 0...100) { editing in
                    if !editing { BrightnessController.setBrightness(Float(brightness / 100)) }
                }
            }
        }
        .tint(.white)
    }
}

private struct QuickActionButton: View {
    let icon: String
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: icon).font(.system(size: 14))
                Text(title).font(.system(size: 9)).lineLimit(1)
            }
            .padding(6)
            .frame(width: 56)
            .background(Color.white.opacity(0.08))
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

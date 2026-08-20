import SwiftUI

struct SettingsView: View {
    @ObservedObject var preferences: PreferencesStore
    @State private var newShortcut = ""

    var body: some View {
        TabView {
            generalTab.tabItem { Label("General", systemImage: "gearshape") }
            modulesTab.tabItem { Label("Modules", systemImage: "square.grid.2x2") }
            shortcutsTab.tabItem { Label("Shortcuts", systemImage: "bolt") }
        }
        .frame(width: 420, height: 340)
    }

    private var generalTab: some View {
        Form {
            Toggle("Launch at login", isOn: $preferences.launchAtLogin)
            Toggle("Expand on hover", isOn: $preferences.expandOnHover)
            VStack(alignment: .leading) {
                Text("Hover delay: \(preferences.hoverDelay, specifier: "%.2f")s")
                Slider(value: $preferences.hoverDelay, in: 0...1, step: 0.05)
            }
            Stepper(value: $preferences.shelfAutoClearMinutes, in: 0...120, step: 5) {
                Text(preferences.shelfAutoClearMinutes == 0
                     ? "Shelf auto-clear: off"
                     : "Shelf auto-clear: \(preferences.shelfAutoClearMinutes)m")
            }
            Toggle("Show a pill on external displays without a notch", isOn: $preferences.showOnAllDisplays)
        }
        .padding()
    }

    private var modulesTab: some View {
        Form {
            ForEach(ModuleID.allCases, id: \.self) { module in
                Toggle(module.displayName, isOn: Binding(
                    get: { preferences.isEnabled(module) },
                    set: { _ in preferences.toggle(module) }
                ))
            }
        }
        .padding()
    }

    private var shortcutsTab: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Pin any Shortcuts app shortcut to Quick Actions.")
                .font(.caption)
                .foregroundStyle(.secondary)
            HStack {
                TextField("Shortcut name", text: $newShortcut)
                Button("Add") {
                    let trimmed = newShortcut.trimmingCharacters(in: .whitespaces)
                    guard !trimmed.isEmpty else { return }
                    preferences.pinnedShortcuts.append(trimmed)
                    newShortcut = ""
                }
            }
            List {
                ForEach(preferences.pinnedShortcuts, id: \.self) { name in
                    Text(name)
                }
                .onDelete { indices in
                    preferences.pinnedShortcuts.remove(atOffsets: indices)
                }
            }
        }
        .padding()
    }
}

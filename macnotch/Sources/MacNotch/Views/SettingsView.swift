import SwiftUI

struct SettingsView: View {
    @ObservedObject var environment: AppEnvironment
    private var preferences: PreferencesStore { environment.preferences }

    var body: some View {
        TabView {
            GeneralSettingsTab(preferences: preferences)
                .tabItem { Label("General", systemImage: "gearshape") }
            ModulesSettingsTab(profiles: environment.profiles)
                .tabItem { Label("Modules", systemImage: "square.grid.2x2") }
            ProfilesSettingsTab(profiles: environment.profiles)
                .tabItem { Label("Profiles", systemImage: "person.crop.rectangle.stack") }
            ConnectorsSettingsTab(
                preferences: preferences,
                git: environment.gitPullRequests,
                jira: environment.jira,
                llm: environment.llmTranslation
            )
            .tabItem { Label("AI + Coding", systemImage: "cpu") }
            ShortcutsSettingsTab(preferences: preferences)
                .tabItem { Label("Shortcuts", systemImage: "bolt") }
        }
        .frame(width: 460, height: 380)
    }
}

private struct GeneralSettingsTab: View {
    @ObservedObject var preferences: PreferencesStore

    var body: some View {
        Form {
            Toggle("Launch at login", isOn: $preferences.launchAtLogin)
            Toggle("Expand on hover", isOn: $preferences.expandOnHover)
            VStack(alignment: .leading) {
                Text("Hover delay: \(preferences.hoverDelay, specifier: "%.2f")s")
                Slider(value: $preferences.hoverDelay, in: 0...1, step: 0.05)
            }
            Stepper(value: $preferences.shelfAutoClearMinutes, in: 0...120, step: 5) {
                Text(preferences.shelfAutoClearMinutes == 0 ? "Shelf auto-clear: off" : "Shelf auto-clear: \(preferences.shelfAutoClearMinutes)m")
            }
            Toggle("Show a pill on external displays without a notch", isOn: $preferences.showOnAllDisplays)
            HStack {
                Text("Summon hotkey")
                Spacer()
                HotKeyRecorderView(keyCode: $preferences.summonHotKeyCode, modifiers: $preferences.summonHotKeyModifiers)
            }
        }
        .padding()
    }
}

private struct ModulesSettingsTab: View {
    @ObservedObject var profiles: ProfileManager
    @State private var selectedProfileID: UUID?

    private var profile: Profile {
        profiles.profiles.first { $0.id == selectedProfileID } ?? profiles.activeProfile
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Picker("Editing profile", selection: Binding(
                get: { selectedProfileID ?? profiles.activeProfileID },
                set: { selectedProfileID = $0 }
            )) {
                ForEach(profiles.profiles) { p in
                    Text(p.name).tag(p.id)
                }
            }
            .labelsHidden()
            .padding(.horizontal)
            .padding(.top)

            Form {
                ForEach(ModuleCategory.allCases, id: \.self) { category in
                    Section(category.displayName) {
                        ForEach(ModuleKind.allCases.filter { $0.category == category }) { module in
                            Toggle(module.displayName, isOn: Binding(
                                get: { profile.enabledModules.contains(module) },
                                set: { _ in profiles.toggleModule(module, in: profile.id) }
                            ))
                        }
                    }
                }
            }
            .padding(.horizontal)
        }
    }
}

private struct ProfilesSettingsTab: View {
    @ObservedObject var profiles: ProfileManager
    @State private var newProfileName = ""

    var body: some View {
        HStack(spacing: 0) {
            List(profiles.profiles) { profile in
                HStack {
                    Text(profile.name)
                    Spacer()
                    if profile.id == profiles.activeProfileID {
                        Image(systemName: "checkmark").font(.system(size: 10))
                    }
                }
                .contentShape(Rectangle())
                .onTapGesture { profiles.activate(profile.id) }
            }
            .frame(width: 160)

            Divider()

            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    TextField("New profile name", text: $newProfileName)
                    Button("Add") {
                        let trimmed = newProfileName.trimmingCharacters(in: .whitespaces)
                        guard !trimmed.isEmpty else { return }
                        profiles.addProfile(named: trimmed)
                        newProfileName = ""
                    }
                }

                Text("Profiles switch what the notch shows. Give one a schedule (start/end time + weekdays) in a future update to have it auto-activate — the underlying model already supports it; this tab currently covers creating, selecting, and deleting profiles.")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                if profiles.profiles.count > 1 {
                    Button("Delete Selected Profile", role: .destructive) {
                        profiles.delete(profiles.activeProfileID)
                    }
                }

                Spacer()
            }
            .padding()
        }
    }
}

private struct ConnectorsSettingsTab: View {
    @ObservedObject var preferences: PreferencesStore
    @ObservedObject var git: GitPullRequestManager
    @ObservedObject var jira: JiraManager
    @ObservedObject var llm: LLMTranslationManager

    @State private var gitToken = ""
    @State private var jiraToken = ""
    @State private var openAIKey = ""

    var body: some View {
        Form {
            Section("AI Coding Session Status File") {
                TextField("Path", text: $preferences.aiSessionStatusFilePath)
                Text("A Claude Code / Cursor hook script writes JSON here; MacNotch just reads it. See README for the expected format.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("Pull Requests") {
                Toggle("Enabled", isOn: Binding(get: { git.config.enabled }, set: { git.config.enabled = $0 }))
                Picker("Provider", selection: Binding(get: { git.config.provider }, set: { git.config.provider = $0 })) {
                    ForEach(GitProvider.allCases, id: \.self) { Text($0.displayName).tag($0) }
                }
                TextField("Username", text: Binding(get: { git.config.username }, set: { git.config.username = $0 }))
                if git.config.provider == .gitlab {
                    TextField("GitLab API base URL", text: Binding(get: { git.config.baseAPIURL }, set: { git.config.baseAPIURL = $0 }))
                }
                SecureField("Personal access token", text: $gitToken)
                    .onAppear { gitToken = git.token ?? "" }
                    .onChange(of: gitToken) { git.token = $0 }
            }

            Section("Jira") {
                Toggle("Enabled", isOn: Binding(get: { jira.config.enabled }, set: { jira.config.enabled = $0 }))
                TextField("Site URL (https://team.atlassian.net)", text: Binding(get: { jira.config.siteURL }, set: { jira.config.siteURL = $0 }))
                TextField("Email", text: Binding(get: { jira.config.email }, set: { jira.config.email = $0 }))
                SecureField("API token", text: $jiraToken)
                    .onAppear { jiraToken = jira.token ?? "" }
                    .onChange(of: jiraToken) { jira.token = $0 }
            }

            Section("Translation") {
                Picker("Provider", selection: Binding(get: { llm.config.provider }, set: { llm.config.provider = $0 })) {
                    ForEach(LLMProvider.allCases, id: \.self) { Text($0.displayName).tag($0) }
                }
                TextField("Target language", text: Binding(get: { llm.config.targetLanguage }, set: { llm.config.targetLanguage = $0 }))
                if llm.config.provider == .openAI {
                    SecureField("OpenAI API key", text: $openAIKey)
                        .onAppear { openAIKey = llm.apiKey ?? "" }
                        .onChange(of: openAIKey) { llm.apiKey = $0 }
                } else {
                    TextField("Ollama base URL", text: Binding(get: { llm.config.ollamaBaseURL }, set: { llm.config.ollamaBaseURL = $0 }))
                    TextField("Ollama model", text: Binding(get: { llm.config.ollamaModel }, set: { llm.config.ollamaModel = $0 }))
                }
            }
        }
        .padding()
    }
}

private struct ShortcutsSettingsTab: View {
    @ObservedObject var preferences: PreferencesStore
    @State private var newShortcut = ""

    var body: some View {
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

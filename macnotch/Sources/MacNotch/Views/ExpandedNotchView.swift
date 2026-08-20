import SwiftUI

/// The expanded notch shows a strip of icons for every module the active
/// profile has enabled (in the profile's chosen order), plus a persistent
/// clock/battery corner. Tapping an icon focuses that module's full view
/// below — this is what lets MacNotch host a couple dozen modules without
/// needing a huge fixed window, closer to how the real product's dashboard
/// + focused-card pattern works.
struct ExpandedNotchView: View {
    @ObservedObject var viewModel: NotchViewModel

    private var environment: AppEnvironment { viewModel.environment }
    private var profile: Profile { environment.profiles.activeProfile }

    private var focused: ModuleKind? {
        if let focusedModule = viewModel.focusedModule, profile.enabledModules.contains(focusedModule) {
            return focusedModule
        }
        return profile.defaultModule ?? profile.orderedEnabledModules.first
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            header
            Divider().overlay(Color.white.opacity(0.12))
            ScrollView(.vertical, showsIndicators: false) {
                content
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(16)
        .foregroundStyle(.white)
    }

    private var header: some View {
        HStack(spacing: 12) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(profile.orderedEnabledModules) { module in
                        Button {
                            viewModel.focusedModule = module
                        } label: {
                            Image(systemName: module.symbolName)
                                .font(.system(size: 12))
                                .frame(width: 26, height: 26)
                                .background(
                                    Circle().fill(module == focused ? Color.white.opacity(0.18) : Color.clear)
                                )
                        }
                        .buttonStyle(.plain)
                        .help(module.displayName)
                    }
                }
            }
            Spacer(minLength: 8)
            ClockModuleView()
        }
    }

    @ViewBuilder
    private var content: some View {
        if let module = focused {
            moduleView(for: module)
        } else {
            Text("No modules enabled for this profile — open Settings to turn some on.")
                .font(.system(size: 11))
                .foregroundStyle(.white.opacity(0.5))
        }
    }

    @ViewBuilder
    private func moduleView(for module: ModuleKind) -> some View {
        switch module {
        case .dashboard:
            DashboardModuleView(launcher: environment.appLauncher, profiles: environment.profiles)
        case .calendarReminders:
            CalendarModuleView(manager: environment.eventKit)
        case .todoList:
            TodoListModuleView(manager: environment.eventKit)
        case .quickNotes:
            QuickNotesModuleView(manager: environment.quickNotes)
        case .pomodoro:
            PomodoroModuleView(manager: environment.pomodoro)
        case .dayProgress:
            DayProgressModuleView(manager: environment.dayProgress)
        case .screenTime:
            ScreenTimeModuleView(manager: environment.screenTime)
        case .nowPlaying:
            NowPlayingModuleView(manager: environment.nowPlaying)
        case .weather:
            WeatherModuleView(manager: environment.weather)
        case .wellbeing:
            WellbeingModuleView(manager: environment.wellbeing)
        case .notificationsGlance:
            NotificationsModuleView(manager: environment.notifications)
        case .aiCodingSessions:
            AICodingSessionModuleView(manager: environment.aiCodingSession)
        case .gitPullRequests:
            GitPullRequestsModuleView(manager: environment.gitPullRequests)
        case .jiraIssues:
            JiraIssuesModuleView(manager: environment.jira)
        case .llmTranslate:
            LLMTranslateModuleView(manager: environment.llmTranslation, clipboard: environment.clipboard)
        case .fileShelf:
            FileShelfModuleView(manager: environment.fileShelf)
        case .windowSnap:
            WindowSnapModuleView()
        case .bluetoothDevices:
            BluetoothDevicesModuleView(manager: environment.bluetooth)
        case .systemStats:
            SystemStatsModuleView(manager: environment.systemStats)
        case .clipboard:
            ClipboardModuleView(manager: environment.clipboard)
        case .battery:
            BatteryModuleView(manager: environment.battery)
        case .clock:
            ClockModuleView()
        case .quickActions:
            QuickActionsModuleView(preferences: environment.preferences)
        }
    }
}

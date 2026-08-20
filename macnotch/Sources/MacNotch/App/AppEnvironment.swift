import Foundation
import Combine

/// The single shared bag of services the whole app reads from — created
/// once in AppDelegate and handed down to every window/view.
final class AppEnvironment: ObservableObject {
    // Core / already-established
    let preferences = PreferencesStore()
    let profiles = ProfileManager()
    let nowPlaying = NowPlayingManager()
    let battery = BatteryManager()
    let fileShelf = FileShelfManager()
    let clipboard = ClipboardManager()

    // Productivity
    let appLauncher = AppLauncherManager()
    let eventKit = EventKitManager()
    let quickNotes = QuickNotesManager()
    let pomodoro = PomodoroManager()
    let dayProgress = DayProgressManager()
    let screenTime = ScreenTimeManager()

    // Daily tools
    let weather = WeatherManager()
    let wellbeing = WellbeingManager()

    // Notifications
    let notifications = NotificationsManager()

    // AI + coding / dev connectors
    let aiCodingSession = AICodingSessionManager()
    let gitPullRequests = GitPullRequestManager()
    let jira = JiraManager()
    let llmTranslation = LLMTranslationManager()

    // System controls
    let bluetooth = BluetoothDeviceManager()
    let systemStats = SystemStatsManager()

    private var cancellables = Set<AnyCancellable>()
    private var lowBatteryAlertSent = false

    func start() {
        nowPlaying.start()
        battery.start()
        clipboard.start()
        eventKit.start()
        // Pomodoro starts on demand (from its module's Start button), not here.
        dayProgress.start()
        screenTime.start()
        weather.start()
        wellbeing.start()
        aiCodingSession.start(watching: preferences.aiSessionStatusFilePath)
        gitPullRequests.start()
        jira.start()
        bluetooth.start()
        systemStats.start()
        profiles.start()

        fileShelf.autoClearMinutes = preferences.shelfAutoClearMinutes
        preferences.$shelfAutoClearMinutes
            .sink { [weak self] minutes in self?.fileShelf.autoClearMinutes = minutes }
            .store(in: &cancellables)
        preferences.$aiSessionStatusFilePath
            .sink { [weak self] path in self?.aiCodingSession.updatePath(path) }
            .store(in: &cancellables)

        pomodoro.onPhaseComplete = { [weak self] finished in
            let message: String
            switch finished {
            case .focus: message = "Focus session complete — take a break."
            case .shortBreak, .longBreak: message = "Break's over — back to it."
            case .idle: return
            }
            self?.notifications.post("Pomodoro", subtitle: message)
        }
        wellbeing.onReminder = { [weak self] title in
            self?.notifications.post(title)
        }
        battery.$percentage
            .combineLatest(battery.$isCharging)
            .sink { [weak self] percentage, isCharging in
                guard let self else { return }
                if percentage <= 15 && !isCharging {
                    if !self.lowBatteryAlertSent {
                        self.notifications.post("Low battery", subtitle: "\(percentage)% remaining")
                        self.lowBatteryAlertSent = true
                    }
                } else {
                    self.lowBatteryAlertSent = false
                }
            }
            .store(in: &cancellables)
    }

    func stop() {
        nowPlaying.stop()
        battery.stop()
        clipboard.stop()
        eventKit.stop()
        pomodoro.pause()
        dayProgress.stop()
        screenTime.stop()
        weather.stop()
        wellbeing.stop()
        aiCodingSession.stop()
        gitPullRequests.stop()
        jira.stop()
        bluetooth.stop()
        systemStats.stop()
        profiles.stop()
    }
}

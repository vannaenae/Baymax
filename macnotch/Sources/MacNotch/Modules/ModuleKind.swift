import Foundation

enum ModuleCategory: String, CaseIterable, Codable {
    case productivity, media, dailyTools, notifications, aiCoding, fileWorkflow, windowManagement, systemControls

    var displayName: String {
        switch self {
        case .productivity: return "Productivity"
        case .media: return "Media"
        case .dailyTools: return "Daily Tools"
        case .notifications: return "Notifications"
        case .aiCoding: return "AI + Coding"
        case .fileWorkflow: return "File Workflow"
        case .windowManagement: return "Window Management"
        case .systemControls: return "System Controls"
        }
    }
}

/// Every card MacNotch can show. Note that a handful of named apps in the
/// feature wishlist this maps to (Spotify / Apple Music / Plex / VLC /
/// NetEase Cloud Music / VOX) are all covered by a single `.nowPlaying`
/// module: on macOS they all report to the same system media-remote layer,
/// so one universal now-playing card covers all of them rather than one
/// bespoke integration per app.
enum ModuleKind: String, CaseIterable, Codable, Identifiable, Hashable {
    case dashboard
    case calendarReminders
    case todoList
    case quickNotes
    case pomodoro
    case dayProgress
    case screenTime
    case nowPlaying
    case weather
    case wellbeing
    case notificationsGlance
    case aiCodingSessions
    case gitPullRequests
    case jiraIssues
    case llmTranslate
    case fileShelf
    case windowSnap
    case bluetoothDevices
    case systemStats
    case clipboard
    case battery
    case clock
    case quickActions

    var id: String { rawValue }

    var category: ModuleCategory {
        switch self {
        case .dashboard, .calendarReminders, .todoList, .quickNotes, .pomodoro, .dayProgress, .screenTime, .clock:
            return .productivity
        case .nowPlaying:
            return .media
        case .weather, .wellbeing:
            return .dailyTools
        case .notificationsGlance:
            return .notifications
        case .aiCodingSessions, .gitPullRequests, .jiraIssues, .llmTranslate:
            return .aiCoding
        case .fileShelf, .clipboard:
            return .fileWorkflow
        case .windowSnap:
            return .windowManagement
        case .bluetoothDevices, .systemStats, .battery, .quickActions:
            return .systemControls
        }
    }

    var displayName: String {
        switch self {
        case .dashboard: return "Dashboard"
        case .calendarReminders: return "Calendar & Reminders"
        case .todoList: return "To-Do List"
        case .quickNotes: return "Quick Notes"
        case .pomodoro: return "Pomodoro Timer"
        case .dayProgress: return "Day Progress"
        case .screenTime: return "Screen Time"
        case .nowPlaying: return "Now Playing"
        case .weather: return "Weather"
        case .wellbeing: return "Wellbeing"
        case .notificationsGlance: return "Notifications"
        case .aiCodingSessions: return "AI Coding Sessions"
        case .gitPullRequests: return "Pull Requests"
        case .jiraIssues: return "Jira Issues"
        case .llmTranslate: return "Translate"
        case .fileShelf: return "File Shelf"
        case .windowSnap: return "Window Snap"
        case .bluetoothDevices: return "Bluetooth Devices"
        case .systemStats: return "System Stats"
        case .clipboard: return "Clipboard History"
        case .battery: return "Battery"
        case .clock: return "Clock"
        case .quickActions: return "Quick Actions"
        }
    }

    var symbolName: String {
        switch self {
        case .dashboard: return "square.grid.3x3.fill"
        case .calendarReminders: return "calendar"
        case .todoList: return "checklist"
        case .quickNotes: return "note.text"
        case .pomodoro: return "timer"
        case .dayProgress: return "chart.bar.xaxis"
        case .screenTime: return "hourglass"
        case .nowPlaying: return "music.note"
        case .weather: return "cloud.sun.fill"
        case .wellbeing: return "heart.fill"
        case .notificationsGlance: return "bell.fill"
        case .aiCodingSessions: return "cpu"
        case .gitPullRequests: return "arrow.triangle.pull"
        case .jiraIssues: return "checkmark.seal"
        case .llmTranslate: return "character.bubble"
        case .fileShelf: return "tray.full"
        case .windowSnap: return "rectangle.split.2x1"
        case .bluetoothDevices: return "b.circle.fill"
        case .systemStats: return "gauge"
        case .clipboard: return "doc.on.clipboard"
        case .battery: return "battery.100"
        case .clock: return "clock.fill"
        case .quickActions: return "bolt.fill"
        }
    }

    /// Modules on by default in a freshly created profile — a reasonably
    /// useful starting set rather than everything at once.
    static var defaultEnabled: Set<ModuleKind> {
        [.nowPlaying, .clock, .battery, .fileShelf, .quickActions, .clipboard, .calendarReminders, .weather]
    }
}

import Foundation

/// Quick actions implemented with public, documented AppleScript commands
/// only (no private APIs). The first time these run, macOS will prompt for
/// Automation permission for MacNotch to control "System Events" — that's
/// expected and only needs to be granted once.
enum SystemActions {
    static func toggleDarkMode() {
        run("""
        tell application "System Events"
            tell appearance preferences
                set dark mode to not dark mode
            end tell
        end tell
        """)
    }

    static func setVolume(_ value: Double) {
        let clamped = Int(max(0, min(100, value)))
        run("set volume output volume \(clamped)")
    }

    private static func run(_ source: String) {
        guard let script = NSAppleScript(source: source) else { return }
        var errorInfo: NSDictionary?
        script.executeAndReturnError(&errorInfo)
        if let errorInfo {
            NSLog("MacNotch: AppleScript error: \(errorInfo)")
        }
    }
}

/// Runs a user-defined Shortcuts.app shortcut by name, so any automation the
/// user has already built (toggle Do Not Disturb, mute mic, run a workflow…)
/// can be pinned to Quick Actions without MacNotch needing to know about it.
enum ShortcutsRunner {
    static func run(_ name: String) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/shortcuts")
        process.arguments = ["run", name]
        do {
            try process.run()
        } catch {
            NSLog("MacNotch: failed to run shortcut '\(name)': \(error.localizedDescription)")
        }
    }
}

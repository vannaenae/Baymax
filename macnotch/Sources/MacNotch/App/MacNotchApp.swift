import SwiftUI

@main
struct MacNotchApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        Settings {
            SettingsView(environment: appDelegate.environment)
        }
    }
}

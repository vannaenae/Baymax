import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    let environment = AppEnvironment()
    var preferences: PreferencesStore { environment.preferences }

    private var statusItem: NSStatusItem?
    private var notchController: NotchWindowController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Accessory apps have no Dock icon and no app menu — exactly what a
        // background utility like this should be. Set at runtime so no
        // Info.plist is required to run via `swift run` during development.
        NSApp.setActivationPolicy(.accessory)

        environment.start()
        setupStatusItem()
        setupNotchWindow()
    }

    func applicationWillTerminate(_ notification: Notification) {
        environment.stop()
    }

    private func setupStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.image = NSImage(
            systemSymbolName: "menubar.dock.rectangle",
            accessibilityDescription: "MacNotch"
        )
        item.menu = buildMenu()
        statusItem = item
    }

    private func buildMenu() -> NSMenu {
        let menu = NSMenu()
        menu.addItem(withTitle: "Settings…", action: #selector(openSettings), keyEquivalent: ",")
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit MacNotch", action: #selector(quit), keyEquivalent: "q")
        for entry in menu.items {
            entry.target = self
        }
        return menu
    }

    @objc private func openSettings() {
        NSApp.activate(ignoringOtherApps: true)
        NSApp.sendAction(Selector(("showSettingsWindow:")), to: nil, from: nil)
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }

    private func setupNotchWindow() {
        guard let screen = primaryScreen() else { return }
        notchController = NotchWindowController(screen: screen, environment: environment)
    }

    private func primaryScreen() -> NSScreen? {
        NSScreen.screens.first { $0.safeAreaInsets.top > 0 } ?? NSScreen.main
    }
}

import AppKit
import Combine

final class AppDelegate: NSObject, NSApplicationDelegate {
    let environment = AppEnvironment()
    var preferences: PreferencesStore { environment.preferences }

    private var statusItem: NSStatusItem?
    private var notchControllers: [NotchWindowController] = []
    private let hotKeyManager = HotKeyManager()
    private var cancellables = Set<AnyCancellable>()

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Accessory apps have no Dock icon and no app menu — exactly what a
        // background utility like this should be. Set at runtime so no
        // Info.plist is required to run via `swift run` during development.
        NSApp.setActivationPolicy(.accessory)

        environment.start()
        setupStatusItem()
        setupNotchWindows()
        setupHotKey()

        preferences.$showOnAllDisplays
            .dropFirst()
            .sink { [weak self] _ in self?.setupNotchWindows() }
            .store(in: &cancellables)

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(screenParametersChanged),
            name: NSApplication.didChangeScreenParametersNotification,
            object: nil
        )
    }

    func applicationWillTerminate(_ notification: Notification) {
        environment.stop()
        hotKeyManager.unregister()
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

        let header = NSMenuItem(title: "Profile", action: nil, keyEquivalent: "")
        header.isEnabled = false
        menu.addItem(header)

        for profile in environment.profiles.profiles {
            let item = NSMenuItem(title: profile.name, action: #selector(switchProfile(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = profile.id
            item.state = profile.id == environment.profiles.activeProfileID ? .on : .off
            menu.addItem(item)
        }

        menu.addItem(.separator())
        let settingsItem = NSMenuItem(title: "Settings…", action: #selector(openSettings), keyEquivalent: ",")
        settingsItem.target = self
        menu.addItem(settingsItem)

        menu.addItem(.separator())
        let quitItem = NSMenuItem(title: "Quit MacNotch", action: #selector(quit), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)

        return menu
    }

    @objc private func switchProfile(_ sender: NSMenuItem) {
        guard let id = sender.representedObject as? UUID else { return }
        environment.profiles.activate(id)
        statusItem?.menu = buildMenu()
    }

    @objc private func openSettings() {
        NSApp.activate(ignoringOtherApps: true)
        NSApp.sendAction(Selector(("showSettingsWindow:")), to: nil, from: nil)
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }

    /// One controller per notch-bearing screen. When "show on external
    /// displays without a notch" is on, every other connected screen gets
    /// the fallback pill too; otherwise MacNotch only appears where there's
    /// an actual notch (falling back to the main screen on machines with
    /// none at all).
    private func setupNotchWindows() {
        notchControllers.removeAll()

        var targetScreens = NSScreen.screens.filter { $0.safeAreaInsets.top > 0 }
        if targetScreens.isEmpty, let main = NSScreen.main {
            targetScreens = [main]
        }

        if preferences.showOnAllDisplays {
            let extras = NSScreen.screens.filter { !targetScreens.contains($0) }
            targetScreens.append(contentsOf: extras)
        }

        notchControllers = targetScreens.map { NotchWindowController(screen: $0, environment: environment) }
    }

    @objc private func screenParametersChanged() {
        setupNotchWindows()
    }

    private func setupHotKey() {
        hotKeyManager.onTrigger = { [weak self] in
            self?.notchControllers.first?.toggleExpanded()
        }
        preferences.$summonHotKeyCode
            .combineLatest(preferences.$summonHotKeyModifiers)
            .sink { [weak self] keyCode, modifiers in
                self?.hotKeyManager.register(keyCode: keyCode, modifiers: modifiers)
            }
            .store(in: &cancellables)
    }
}

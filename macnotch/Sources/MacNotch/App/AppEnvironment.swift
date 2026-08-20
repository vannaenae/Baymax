import Foundation
import Combine

/// The single shared bag of services the whole app reads from — created
/// once in AppDelegate and handed down to every view/window.
final class AppEnvironment: ObservableObject {
    let preferences = PreferencesStore()
    let nowPlaying = NowPlayingManager()
    let battery = BatteryManager()
    let fileShelf = FileShelfManager()
    let clipboard = ClipboardManager()

    private var cancellables = Set<AnyCancellable>()

    func start() {
        nowPlaying.start()
        battery.start()
        clipboard.start()
        fileShelf.autoClearMinutes = preferences.shelfAutoClearMinutes

        preferences.$shelfAutoClearMinutes
            .sink { [weak self] minutes in self?.fileShelf.autoClearMinutes = minutes }
            .store(in: &cancellables)
    }

    func stop() {
        nowPlaying.stop()
        battery.stop()
        clipboard.stop()
    }
}

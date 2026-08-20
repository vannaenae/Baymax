import Foundation
import ServiceManagement

/// Registers MacNotch as a login item using the modern SMAppService API.
/// Only works reliably once MacNotch is built and run as a proper signed
/// .app bundle (see scripts/build-app.sh) — `swift run` during development
/// won't have a stable bundle identity to register.
final class LoginItemManager {
    static let shared = LoginItemManager()
    private init() {}

    func setEnabled(_ enabled: Bool) {
        do {
            if enabled {
                if SMAppService.mainApp.status == .enabled { return }
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            NSLog("MacNotch: failed to update login item: \(error.localizedDescription)")
        }
    }
}

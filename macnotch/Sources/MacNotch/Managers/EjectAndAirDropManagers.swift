import Foundation
import AppKit

enum EjectManager {
    static func ejectableVolumes() -> [URL] {
        let keys: [URLResourceKey] = [.volumeIsEjectableKey, .volumeIsRemovableKey]
        guard let mounted = FileManager.default.mountedVolumeURLs(includingResourceValuesForKeys: keys, options: [.skipHiddenVolumes]) else {
            return []
        }
        return mounted.filter { url in
            let values = try? url.resourceValues(forKeys: Set(keys))
            return (values?.volumeIsEjectable ?? false) || (values?.volumeIsRemovable ?? false)
        }
    }

    static func eject(_ url: URL) {
        do {
            try NSWorkspace.shared.unmountAndEjectDevice(at: url)
        } catch {
            NSLog("MacNotch: failed to eject \(url.path): \(error.localizedDescription)")
        }
    }
}

/// Hands files to the system share sheet's AirDrop service — the public,
/// documented way to trigger AirDrop programmatically.
enum AirDropManager {
    static func share(_ urls: [URL]) {
        guard let service = NSSharingService(named: .sendViaAirDrop), service.canPerform(withItems: urls) else { return }
        service.perform(withItems: urls)
    }
}

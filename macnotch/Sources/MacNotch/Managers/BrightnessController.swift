import Foundation
import IOKit

/// Reads/sets the built-in display's brightness via the public IOKit
/// IODisplay parameter APIs (IODisplayGetFloatParameter /
/// IODisplaySetFloatParameter) — the same public mechanism the long-lived
/// open-source `brightness` CLI tool uses. Not every display supports this
/// (some external monitors only expose brightness via DDC/CI, which this
/// doesn't attempt), so calls simply no-op if unsupported.
enum BrightnessController {
    static func currentBrightness() -> Float? {
        guard let service = displayService() else { return nil }
        defer { IOObjectRelease(service) }
        var brightness: Float = 0
        let result = IODisplayGetFloatParameter(service, 0, kIODisplayBrightnessKey as CFString, &brightness)
        return result == kIOReturnSuccess ? brightness : nil
    }

    static func setBrightness(_ value: Float) {
        guard let service = displayService() else { return }
        defer { IOObjectRelease(service) }
        IODisplaySetFloatParameter(service, 0, kIODisplayBrightnessKey as CFString, max(0, min(1, value)))
    }

    private static func displayService() -> io_service_t? {
        var iterator: io_iterator_t = 0
        guard IOServiceGetMatchingServices(kIOMasterPortDefault, IOServiceMatching("IODisplayConnect"), &iterator) == KERN_SUCCESS else {
            return nil
        }
        defer { IOObjectRelease(iterator) }
        let service = IOIteratorNext(iterator)
        return service == 0 ? nil : service
    }
}

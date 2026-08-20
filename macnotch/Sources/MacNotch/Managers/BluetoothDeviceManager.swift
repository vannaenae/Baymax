import Foundation
import Combine
import IOBluetooth
import IOKit

struct BluetoothDeviceSummary: Identifiable {
    let id: String
    let name: String
    let isConnected: Bool
    let batteryPercent: Int?
}

/// Paired-device listing and connection state come from the public
/// IOBluetooth framework. Per-device battery percentage (AirPods, Magic
/// Keyboard/Mouse/Trackpad, game controllers) has no public API — Control
/// Center reads it from a private IOKit registry property, which this
/// reads the same best-effort way several open-source Bluetooth-battery
/// utilities do. If it's unavailable for a given device, `batteryPercent`
/// is simply nil rather than a guess.
final class BluetoothDeviceManager: ObservableObject {
    @Published var devices: [BluetoothDeviceSummary] = []

    private var timer: Timer?

    func start() {
        refresh()
        timer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
            self?.refresh()
        }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    func refresh() {
        guard let paired = IOBluetoothDevice.pairedDevices() as? [IOBluetoothDevice] else {
            devices = []
            return
        }
        devices = paired.map { device in
            BluetoothDeviceSummary(
                id: device.addressString ?? UUID().uuidString,
                name: device.name ?? "Unknown device",
                isConnected: device.isConnected(),
                batteryPercent: Self.batteryPercent(for: device)
            )
        }
    }

    private static func batteryPercent(for device: IOBluetoothDevice) -> Int? {
        guard device.isConnected(), let addressString = device.addressString else { return nil }

        var iterator: io_iterator_t = 0
        guard IOServiceGetMatchingServices(kIOMasterPortDefault, IOServiceMatching("IOBluetoothDevice"), &iterator) == KERN_SUCCESS else {
            return nil
        }
        defer { IOObjectRelease(iterator) }

        var service = IOIteratorNext(iterator)
        while service != 0 {
            defer { service = IOIteratorNext(iterator) }
            guard let props = propertyDictionary(for: service) else { continue }
            guard let entryAddress = props["DeviceAddress"] as? String,
                  entryAddress.caseInsensitiveCompare(addressString) == .orderedSame else { continue }
            if let percent = props["BatteryPercent"] as? Int {
                return percent
            }
        }
        return nil
    }

    private static func propertyDictionary(for service: io_object_t) -> [String: Any]? {
        var unmanagedProps: Unmanaged<CFMutableDictionary>?
        let result = IORegistryEntryCreateCFProperties(service, &unmanagedProps, kCFAllocatorDefault, 0)
        guard result == KERN_SUCCESS else { return nil }
        return unmanagedProps?.takeRetainedValue() as? [String: Any]
    }
}

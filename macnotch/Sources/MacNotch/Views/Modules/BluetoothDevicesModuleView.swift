import SwiftUI

struct BluetoothDevicesModuleView: View {
    @ObservedObject var manager: BluetoothDeviceManager

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("Bluetooth Devices", systemImage: "b.circle.fill")
                .font(.system(size: 11, weight: .semibold))

            if manager.devices.isEmpty {
                Text("No paired devices found.").font(.system(size: 10)).foregroundStyle(.white.opacity(0.4))
            } else {
                ForEach(manager.devices) { device in
                    HStack {
                        Circle().fill(device.isConnected ? Color.green : Color.gray).frame(width: 6, height: 6)
                        Text(device.name).font(.system(size: 10)).lineLimit(1)
                        Spacer()
                        if let battery = device.batteryPercent {
                            Text("\(battery)%").font(.system(size: 9)).foregroundStyle(.white.opacity(0.5))
                        }
                    }
                }
            }
        }
    }
}

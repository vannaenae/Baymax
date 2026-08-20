import SwiftUI
import Carbon.HIToolbox

struct HotKeyRecorderView: View {
    @Binding var keyCode: UInt32
    @Binding var modifiers: UInt32
    @State private var isRecording = false
    @State private var monitor: Any?

    var body: some View {
        HStack {
            Text(keyCode == 0 ? "Not set" : description)
                .font(.system(size: 11))
                .frame(minWidth: 90, alignment: .leading)
            Button(isRecording ? "Press keys…" : "Record") {
                isRecording ? stopRecording() : startRecording()
            }
            if keyCode != 0 {
                Button("Clear") { keyCode = 0; modifiers = 0 }
            }
        }
    }

    private var description: String {
        var parts: [String] = []
        if modifiers & UInt32(controlKey) != 0 { parts.append("⌃") }
        if modifiers & UInt32(optionKey) != 0 { parts.append("⌥") }
        if modifiers & UInt32(shiftKey) != 0 { parts.append("⇧") }
        if modifiers & UInt32(cmdKey) != 0 { parts.append("⌘") }
        parts.append(KeyCodeNames.name(for: keyCode))
        return parts.joined()
    }

    private func startRecording() {
        isRecording = true
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            keyCode = UInt32(event.keyCode)
            var carbonModifiers: UInt32 = 0
            if event.modifierFlags.contains(.control) { carbonModifiers |= UInt32(controlKey) }
            if event.modifierFlags.contains(.option) { carbonModifiers |= UInt32(optionKey) }
            if event.modifierFlags.contains(.shift) { carbonModifiers |= UInt32(shiftKey) }
            if event.modifierFlags.contains(.command) { carbonModifiers |= UInt32(cmdKey) }
            modifiers = carbonModifiers
            stopRecording()
            return nil
        }
    }

    private func stopRecording() {
        isRecording = false
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
    }
}

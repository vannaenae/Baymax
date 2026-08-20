import SwiftUI

struct PomodoroModuleView: View {
    @ObservedObject var manager: PomodoroManager
    @State private var showSettings = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("Pomodoro", systemImage: "timer")
                    .font(.system(size: 11, weight: .semibold))
                Spacer()
                Button {
                    showSettings.toggle()
                } label: {
                    Image(systemName: "slider.horizontal.3").font(.system(size: 10))
                }
                .buttonStyle(.plain)
                .disabled(manager.isRunning)
            }

            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(phaseLabel)
                        .font(.system(size: 10))
                        .foregroundStyle(.white.opacity(0.6))
                    Text(manager.formattedRemaining)
                        .font(.system(size: 26, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                }
                Spacer()
                VStack(spacing: 6) {
                    Button(manager.isRunning ? "Pause" : "Start") {
                        manager.isRunning ? manager.pause() : manager.start()
                    }
                    HStack(spacing: 10) {
                        Button("Skip") { manager.skip() }
                        Button("Reset") { manager.reset() }
                    }
                    .font(.system(size: 9))
                }
                .font(.system(size: 11))
            }

            if showSettings {
                durationSettings
            }

            Text("\(manager.completedFocusSessions) focus sessions completed")
                .font(.system(size: 9))
                .foregroundStyle(.white.opacity(0.4))
        }
    }

    private var durationSettings: some View {
        VStack(alignment: .leading, spacing: 4) {
            durationStepper("Focus", binding: Binding(get: { manager.focusMinutes }, set: { manager.focusMinutes = $0 }))
            durationStepper("Short break", binding: Binding(get: { manager.shortBreakMinutes }, set: { manager.shortBreakMinutes = $0 }))
            durationStepper("Long break", binding: Binding(get: { manager.longBreakMinutes }, set: { manager.longBreakMinutes = $0 }))
        }
        .padding(6)
        .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(Color.white.opacity(0.06)))
    }

    private func durationStepper(_ label: String, binding: Binding<Int>) -> some View {
        Stepper(value: binding, in: 1...90) {
            HStack {
                Text(label).font(.system(size: 10))
                Spacer()
                Text("\(binding.wrappedValue)m").font(.system(size: 10)).foregroundStyle(.white.opacity(0.6))
            }
        }
    }

    private var phaseLabel: String {
        switch manager.phase {
        case .focus: return "Focus"
        case .shortBreak: return "Short Break"
        case .longBreak: return "Long Break"
        case .idle: return "Ready"
        }
    }
}

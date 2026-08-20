import SwiftUI

struct WellbeingModuleView: View {
    @ObservedObject var manager: WellbeingManager

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Wellbeing", systemImage: "heart.fill")
                .font(.system(size: 11, weight: .semibold))

            HStack {
                Toggle(isOn: Binding(get: { manager.waterEnabled }, set: { manager.waterEnabled = $0; manager.restartTimersFromCurrentSettings() })) {
                    Text("Water reminders").font(.system(size: 10))
                }
                Spacer()
                Text("\(manager.waterGlassesToday) 💧").font(.system(size: 10))
                Button("+1") { manager.logWaterGlass() }.font(.system(size: 9))
            }

            Toggle(isOn: Binding(get: { manager.movementEnabled }, set: { manager.movementEnabled = $0; manager.restartTimersFromCurrentSettings() })) {
                Text("Movement breaks").font(.system(size: 10))
            }

            Toggle(isOn: Binding(get: { manager.eyeBreakEnabled }, set: { manager.eyeBreakEnabled = $0; manager.restartTimersFromCurrentSettings() })) {
                Text("20-20-20 eye breaks").font(.system(size: 10))
            }

            Divider().overlay(Color.white.opacity(0.1))

            HStack {
                Text(manager.isBreathing ? manager.breathingPhase : "Guided breathing")
                    .font(.system(size: 11))
                Spacer()
                Button(manager.isBreathing ? "Stop" : "Start") {
                    manager.isBreathing ? manager.stopBreathingExercise() : manager.startBreathingExercise()
                }
                .font(.system(size: 10))
            }
        }
        .toggleStyle(.switch)
    }
}

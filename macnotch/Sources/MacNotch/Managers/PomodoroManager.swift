import Foundation
import Combine

enum PomodoroPhase: String {
    case focus, shortBreak, longBreak, idle
}

final class PomodoroManager: ObservableObject {
    @Published var phase: PomodoroPhase = .idle
    @Published var remainingSeconds: Int = 0
    @Published var completedFocusSessions: Int = 0
    @Published var isRunning = false

    @Published var focusMinutes = 25
    @Published var shortBreakMinutes = 5
    @Published var longBreakMinutes = 15
    var sessionsUntilLongBreak = 4

    /// Called on every phase transition so a caller (e.g. the notifications
    /// module) can surface an in-notch alert.
    var onPhaseComplete: ((PomodoroPhase) -> Void)?

    private var timer: Timer?

    func start() {
        guard !isRunning else { return }
        if phase == .idle { beginPhase(.focus) }
        isRunning = true
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            self?.tick()
        }
    }

    func pause() {
        isRunning = false
        timer?.invalidate()
        timer = nil
    }

    func reset() {
        pause()
        phase = .idle
        remainingSeconds = 0
        completedFocusSessions = 0
    }

    func skip() {
        advancePhase()
    }

    private func tick() {
        guard remainingSeconds > 0 else {
            advancePhase()
            return
        }
        remainingSeconds -= 1
    }

    private func advancePhase() {
        let finished = phase
        switch phase {
        case .focus:
            completedFocusSessions += 1
            let next: PomodoroPhase = completedFocusSessions % sessionsUntilLongBreak == 0 ? .longBreak : .shortBreak
            beginPhase(next)
        case .shortBreak, .longBreak, .idle:
            beginPhase(.focus)
        }
        onPhaseComplete?(finished)
    }

    private func beginPhase(_ newPhase: PomodoroPhase) {
        phase = newPhase
        switch newPhase {
        case .focus: remainingSeconds = focusMinutes * 60
        case .shortBreak: remainingSeconds = shortBreakMinutes * 60
        case .longBreak: remainingSeconds = longBreakMinutes * 60
        case .idle: remainingSeconds = 0
        }
    }

    var formattedRemaining: String {
        String(format: "%02d:%02d", remainingSeconds / 60, remainingSeconds % 60)
    }
}

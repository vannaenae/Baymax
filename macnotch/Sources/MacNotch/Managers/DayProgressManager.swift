import Foundation
import Combine

final class DayProgressManager: ObservableObject {
    @Published var dayFraction: Double = 0
    @Published var weekFraction: Double = 0
    @Published var yearFraction: Double = 0

    private var timer: Timer?

    func start() {
        refresh()
        timer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
            self?.refresh()
        }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    private func refresh() {
        let calendar = Calendar.current
        let now = Date()

        if let day = calendar.dateInterval(of: .day, for: now) {
            dayFraction = now.timeIntervalSince(day.start) / day.duration
        }
        if let week = calendar.dateInterval(of: .weekOfYear, for: now) {
            weekFraction = now.timeIntervalSince(week.start) / week.duration
        }
        if let year = calendar.dateInterval(of: .year, for: now) {
            yearFraction = now.timeIntervalSince(year.start) / year.duration
        }
    }
}

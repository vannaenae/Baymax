import Foundation
import EventKit
import Combine

struct CalendarEventSummary: Identifiable {
    let id: String
    let title: String
    let startDate: Date
    let endDate: Date
    let isAllDay: Bool
}

struct ReminderItem: Identifiable, Equatable {
    let id: String
    let title: String
    let isCompleted: Bool
    let dueDate: Date?
}

/// Backs both the Calendar & Reminders glance and the Reminders-synced
/// To-Do List module. Both read/write through the same EventKit store the
/// Reminders and Calendar apps use, so anything added here shows up there
/// too, and vice versa.
final class EventKitManager: ObservableObject {
    @Published var eventsAuthorized = false
    @Published var remindersAuthorized = false
    @Published var upcomingEvents: [CalendarEventSummary] = []
    @Published var reminders: [ReminderItem] = []

    private let store = EKEventStore()
    private var refreshTimer: Timer?

    func start() {
        requestAccess()
        refreshTimer = Timer.scheduledTimer(withTimeInterval: 300, repeats: true) { [weak self] _ in
            self?.refresh()
        }
    }

    func stop() {
        refreshTimer?.invalidate()
        refreshTimer = nil
    }

    func refresh() {
        if eventsAuthorized { refreshEvents() }
        if remindersAuthorized { refreshReminders() }
    }

    private func requestAccess() {
        if #available(macOS 14.0, *) {
            store.requestFullAccessToEvents { [weak self] granted, _ in
                DispatchQueue.main.async {
                    self?.eventsAuthorized = granted
                    if granted { self?.refreshEvents() }
                }
            }
            store.requestFullAccessToReminders { [weak self] granted, _ in
                DispatchQueue.main.async {
                    self?.remindersAuthorized = granted
                    if granted { self?.refreshReminders() }
                }
            }
        } else {
            store.requestAccess(to: .event) { [weak self] granted, _ in
                DispatchQueue.main.async {
                    self?.eventsAuthorized = granted
                    if granted { self?.refreshEvents() }
                }
            }
            store.requestAccess(to: .reminder) { [weak self] granted, _ in
                DispatchQueue.main.async {
                    self?.remindersAuthorized = granted
                    if granted { self?.refreshReminders() }
                }
            }
        }
    }

    private func refreshEvents() {
        let calendar = Calendar.current
        let start = Date()
        guard let end = calendar.date(byAdding: .day, value: 3, to: start) else { return }
        let predicate = store.predicateForEvents(withStart: start, end: end, calendars: nil)
        let events = store.events(matching: predicate)
            .sorted { $0.startDate < $1.startDate }
            .prefix(5)

        upcomingEvents = events.map {
            CalendarEventSummary(
                id: $0.eventIdentifier ?? UUID().uuidString,
                title: $0.title ?? "Untitled",
                startDate: $0.startDate,
                endDate: $0.endDate,
                isAllDay: $0.isAllDay
            )
        }
    }

    private func refreshReminders() {
        let predicate = store.predicateForIncompleteReminders(withDueDateStarting: nil, ending: nil, calendars: nil)
        store.fetchReminders(matching: predicate) { [weak self] fetched in
            // EKReminder.dueDateComponents don't carry their own Calendar
            // reference, so DateComponents.date (which relies on that)
            // would return nil here — go through Calendar.current instead.
            func dueDate(for reminder: EKReminder) -> Date? {
                guard let components = reminder.dueDateComponents else { return nil }
                return Calendar.current.date(from: components)
            }

            let items = (fetched ?? [])
                .sorted { (dueDate(for: $0) ?? .distantFuture) < (dueDate(for: $1) ?? .distantFuture) }
                .map {
                    ReminderItem(
                        id: $0.calendarItemIdentifier,
                        title: $0.title ?? "Untitled",
                        isCompleted: $0.isCompleted,
                        dueDate: dueDate(for: $0)
                    )
                }
            DispatchQueue.main.async {
                self?.reminders = items
            }
        }
    }

    func addReminder(title: String) {
        guard remindersAuthorized else { return }
        let reminder = EKReminder(eventStore: store)
        reminder.title = title
        reminder.calendar = store.defaultCalendarForNewReminders()
        do {
            try store.save(reminder, commit: true)
            refreshReminders()
        } catch {
            NSLog("MacNotch: failed to add reminder: \(error.localizedDescription)")
        }
    }

    func toggleReminder(_ item: ReminderItem) {
        guard remindersAuthorized, let reminder = store.calendarItem(withIdentifier: item.id) as? EKReminder else { return }
        reminder.isCompleted.toggle()
        reminder.completionDate = reminder.isCompleted ? Date() : nil
        try? store.save(reminder, commit: true)
        refreshReminders()
    }
}

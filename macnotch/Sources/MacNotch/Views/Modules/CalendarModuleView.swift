import SwiftUI

struct CalendarModuleView: View {
    @ObservedObject var manager: EventKitManager

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Calendar & Reminders", systemImage: "calendar")
                .font(.system(size: 11, weight: .semibold))

            if !manager.eventsAuthorized {
                Text("Grant Calendar access in System Settings to see upcoming events.")
                    .font(.system(size: 10))
                    .foregroundStyle(.white.opacity(0.5))
            } else if manager.upcomingEvents.isEmpty {
                Text("Nothing on the calendar in the next few days.")
                    .font(.system(size: 10))
                    .foregroundStyle(.white.opacity(0.5))
            } else {
                ForEach(manager.upcomingEvents) { event in
                    HStack {
                        Circle().fill(Color.white.opacity(0.4)).frame(width: 5, height: 5)
                        Text(event.title).font(.system(size: 11)).lineLimit(1)
                        Spacer()
                        Text(event.isAllDay ? "All day" : event.startDate.formatted(date: .omitted, time: .shortened))
                            .font(.system(size: 10))
                            .foregroundStyle(.white.opacity(0.5))
                    }
                }
            }

            if !manager.remindersAuthorized {
                Text("Grant Reminders access to see your to-dos here too.")
                    .font(.system(size: 10))
                    .foregroundStyle(.white.opacity(0.5))
            } else {
                let dueSoon = manager.reminders.prefix(3)
                if !dueSoon.isEmpty {
                    Divider().overlay(Color.white.opacity(0.1))
                    ForEach(Array(dueSoon)) { reminder in
                        HStack {
                            Image(systemName: "circle").font(.system(size: 9))
                            Text(reminder.title).font(.system(size: 11)).lineLimit(1)
                        }
                        .foregroundStyle(.white.opacity(0.8))
                    }
                }
            }
        }
    }
}

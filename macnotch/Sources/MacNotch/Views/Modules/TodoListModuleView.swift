import SwiftUI

/// A to-do list that reads and writes straight through EventKit's Reminders
/// store — anything added or checked off here shows up in Reminders.app
/// too, and vice versa.
struct TodoListModuleView: View {
    @ObservedObject var manager: EventKitManager
    @State private var newItemTitle = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("To-Do List", systemImage: "checklist")
                .font(.system(size: 11, weight: .semibold))

            if !manager.remindersAuthorized {
                Text("Grant Reminders access in System Settings to use this.")
                    .font(.system(size: 10))
                    .foregroundStyle(.white.opacity(0.5))
            } else {
                HStack {
                    TextField("Add a to-do…", text: $newItemTitle)
                        .textFieldStyle(.plain)
                        .font(.system(size: 11))
                    Button("Add") {
                        let trimmed = newItemTitle.trimmingCharacters(in: .whitespaces)
                        guard !trimmed.isEmpty else { return }
                        manager.addReminder(title: trimmed)
                        newItemTitle = ""
                    }
                    .font(.system(size: 10))
                }

                if manager.reminders.isEmpty {
                    Text("All caught up.")
                        .font(.system(size: 10))
                        .foregroundStyle(.white.opacity(0.4))
                } else {
                    ScrollView(.vertical, showsIndicators: false) {
                        VStack(alignment: .leading, spacing: 4) {
                            ForEach(manager.reminders.prefix(8)) { reminder in
                                Button {
                                    manager.toggleReminder(reminder)
                                } label: {
                                    HStack {
                                        Image(systemName: reminder.isCompleted ? "checkmark.circle.fill" : "circle")
                                        Text(reminder.title).font(.system(size: 11)).lineLimit(1)
                                    }
                                }
                                .buttonStyle(.plain)
                                .foregroundStyle(.white.opacity(0.85))
                            }
                        }
                    }
                    .frame(maxHeight: 120)
                }
            }
        }
    }
}

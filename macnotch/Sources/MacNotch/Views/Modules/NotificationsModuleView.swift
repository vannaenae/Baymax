import SwiftUI

struct NotificationsModuleView: View {
    @ObservedObject var manager: NotificationsManager

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Label("Notifications", systemImage: "bell.fill")
                    .font(.system(size: 11, weight: .semibold))
                Spacer()
                if !manager.alerts.isEmpty {
                    Button("Clear") { manager.clear() }
                        .buttonStyle(.plain)
                        .font(.system(size: 10))
                        .foregroundStyle(.white.opacity(0.6))
                }
            }

            Text("MacNotch can't read macOS's own Notification Center — no app can. These are alerts MacNotch itself generates.")
                .font(.system(size: 8))
                .foregroundStyle(.white.opacity(0.35))

            if manager.alerts.isEmpty {
                Text("Nothing yet.")
                    .font(.system(size: 10))
                    .foregroundStyle(.white.opacity(0.4))
            } else {
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(manager.alerts) { alert in
                            HStack(alignment: .top) {
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(alert.title).font(.system(size: 10, weight: .medium))
                                    if let subtitle = alert.subtitle {
                                        Text(subtitle).font(.system(size: 9)).foregroundStyle(.white.opacity(0.5))
                                    }
                                }
                                Spacer()
                                Button {
                                    manager.dismiss(alert)
                                } label: {
                                    Image(systemName: "xmark").font(.system(size: 8))
                                }
                                .buttonStyle(.plain)
                                .foregroundStyle(.white.opacity(0.4))
                            }
                        }
                    }
                }
                .frame(maxHeight: 120)
            }
        }
    }
}

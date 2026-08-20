import SwiftUI

struct ExpandedNotchView: View {
    @ObservedObject var viewModel: NotchViewModel

    private var preferences: PreferencesStore { viewModel.environment.preferences }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 16) {
                if preferences.isEnabled(.nowPlaying) {
                    NowPlayingModuleView(manager: viewModel.environment.nowPlaying)
                }

                Spacer(minLength: 0)

                VStack(alignment: .trailing, spacing: 8) {
                    if preferences.isEnabled(.clock) {
                        ClockModuleView()
                    }
                    if preferences.isEnabled(.battery) {
                        BatteryModuleView(manager: viewModel.environment.battery)
                    }
                }
            }

            if preferences.isEnabled(.fileShelf) {
                FileShelfModuleView(manager: viewModel.environment.fileShelf)
            }

            if preferences.isEnabled(.quickActions) {
                QuickActionsModuleView(preferences: preferences)
            }

            if preferences.isEnabled(.clipboard) {
                ClipboardModuleView(manager: viewModel.environment.clipboard)
            }
        }
        .padding(16)
        .foregroundStyle(.white)
    }
}

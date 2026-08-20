import SwiftUI

/// The at-rest pill. Deliberately minimal — a couple of tiny glyphs that
/// hint something's available, nothing that competes with the real notch.
struct CollapsedNotchView: View {
    @ObservedObject var viewModel: NotchViewModel

    var body: some View {
        HStack(spacing: 6) {
            if viewModel.environment.nowPlaying.info.isPlaying {
                Image(systemName: "waveform")
                    .font(.system(size: 10))
                    .foregroundStyle(.white.opacity(0.8))
            }
            if !viewModel.environment.fileShelf.items.isEmpty {
                Image(systemName: "tray.full.fill")
                    .font(.system(size: 10))
                    .foregroundStyle(.white.opacity(0.8))
            }
        }
    }
}

import SwiftUI

struct NowPlayingModuleView: View {
    @ObservedObject var manager: NowPlayingManager

    var body: some View {
        HStack(spacing: 10) {
            artwork
            VStack(alignment: .leading, spacing: 2) {
                Text(displayTitle)
                    .font(.system(size: 12, weight: .semibold))
                    .lineLimit(1)
                if let artist = manager.info.artist, !artist.isEmpty {
                    Text(artist)
                        .font(.system(size: 11))
                        .foregroundStyle(.white.opacity(0.6))
                        .lineLimit(1)
                }
                HStack(spacing: 14) {
                    Button(action: manager.previous) { Image(systemName: "backward.fill") }
                    Button(action: manager.togglePlayPause) {
                        Image(systemName: manager.info.isPlaying ? "pause.fill" : "play.fill")
                    }
                    Button(action: manager.next) { Image(systemName: "forward.fill") }
                }
                .buttonStyle(.plain)
                .font(.system(size: 12))
                .disabled(!manager.isAvailable)
                .opacity(manager.isAvailable ? 1 : 0.35)
                .padding(.top, 2)
            }
        }
        .frame(maxWidth: 200, alignment: .leading)
    }

    private var displayTitle: String {
        guard manager.isAvailable, let title = manager.info.title, !title.isEmpty else {
            return "Nothing playing"
        }
        return title
    }

    @ViewBuilder
    private var artwork: some View {
        if let image = manager.info.artwork {
            Image(nsImage: image)
                .resizable()
                .aspectRatio(contentMode: .fill)
                .frame(width: 44, height: 44)
                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
        } else {
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .fill(Color.white.opacity(0.12))
                .frame(width: 44, height: 44)
                .overlay(
                    Image(systemName: "music.note")
                        .foregroundStyle(.white.opacity(0.4))
                )
        }
    }
}

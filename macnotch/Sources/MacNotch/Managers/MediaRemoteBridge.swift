import Foundation
import AppKit

// MARK: - Now Playing model

struct NowPlayingInfo {
    var title: String?
    var artist: String?
    var album: String?
    var artwork: NSImage?
    var isPlaying: Bool = false

    init() {}

    init(dictionary: [String: Any]) {
        title = dictionary["kMRMediaRemoteNowPlayingInfoTitle"] as? String
        artist = dictionary["kMRMediaRemoteNowPlayingInfoArtist"] as? String
        album = dictionary["kMRMediaRemoteNowPlayingInfoAlbum"] as? String
        if let data = dictionary["kMRMediaRemoteNowPlayingInfoArtworkData"] as? Data {
            artwork = NSImage(data: data)
        }
        if let rate = dictionary["kMRMediaRemoteNowPlayingInfoPlaybackRate"] as? Double {
            isPlaying = rate > 0
        }
    }
}

enum MediaRemoteCommand: Int {
    case play = 0
    case pause = 1
    case togglePlayPause = 2
    case stop = 3
    case nextTrack = 4
    case previousTrack = 5
}

// MARK: - Private framework glue
//
// NOTE ON THIS FILE: There is no public, documented API on macOS for reading
// "what's currently playing system-wide" (across Music, Spotify, Podcasts,
// Safari, etc). Control Center's Now Playing widget — and every open-source
// notch utility that shows a universal now-playing card — gets this data by
// talking to Apple's private MediaRemote.framework. That's what this file
// does, via dlopen/dlsym rather than linking against it directly.
//
// This is undocumented and unsupported: Apple can change the symbol names,
// the dictionary keys, or restrict access entirely in a future macOS release
// without notice. Every call below fails soft — `isLoaded` gates all of it,
// so if this framework ever stops responding, NowPlayingManager just reports
// "unavailable" and the rest of MacNotch (file shelf, clipboard, battery,
// clock, quick actions) keeps working normally.

private typealias MRGetNowPlayingInfoFn = @convention(c) (
    DispatchQueue,
    @escaping @convention(block) ([String: Any]) -> Void
) -> Void

private typealias MRRegisterForNotificationsFn = @convention(c) (DispatchQueue) -> Void
private typealias MRSendCommandFn = @convention(c) (Int, [String: Any]?) -> Bool

final class MediaRemoteBridge: NSObject {
    private(set) var isLoaded = false

    var onNowPlayingInfoChanged: ((NowPlayingInfo) -> Void)?

    private var getNowPlayingInfoFn: MRGetNowPlayingInfoFn?
    private var registerFn: MRRegisterForNotificationsFn?
    private var sendCommandFn: MRSendCommandFn?

    private let distributedCenter = DistributedNotificationCenter.default()

    override init() {
        super.init()
        load()
    }

    private func load() {
        guard let handle = dlopen(
            "/System/Library/PrivateFrameworks/MediaRemote.framework/MediaRemote",
            RTLD_NOW
        ) else { return }

        guard
            let getInfoSym = dlsym(handle, "MRMediaRemoteGetNowPlayingInfo"),
            let registerSym = dlsym(handle, "MRMediaRemoteRegisterForNowPlayingNotifications"),
            let sendCommandSym = dlsym(handle, "MRMediaRemoteSendCommand")
        else { return }

        getNowPlayingInfoFn = unsafeBitCast(getInfoSym, to: MRGetNowPlayingInfoFn.self)
        registerFn = unsafeBitCast(registerSym, to: MRRegisterForNotificationsFn.self)
        sendCommandFn = unsafeBitCast(sendCommandSym, to: MRSendCommandFn.self)

        isLoaded = true
        registerFn?(DispatchQueue.main)

        distributedCenter.addObserver(
            self,
            selector: #selector(handleNowPlayingChange),
            name: NSNotification.Name("kMRMediaRemoteNowPlayingInfoDidChangeNotification"),
            object: nil
        )
    }

    @objc private func handleNowPlayingChange() {
        requestNowPlayingInfo()
    }

    func requestNowPlayingInfo() {
        guard let getNowPlayingInfoFn else { return }
        getNowPlayingInfoFn(DispatchQueue.main) { [weak self] info in
            self?.onNowPlayingInfoChanged?(NowPlayingInfo(dictionary: info))
        }
    }

    func send(_ command: MediaRemoteCommand) {
        _ = sendCommandFn?(command.rawValue, nil)
    }
}

// MARK: - Public-facing manager

final class NowPlayingManager: ObservableObject {
    @Published var info = NowPlayingInfo()
    @Published var isAvailable = false

    private let bridge = MediaRemoteBridge()
    private var refreshTimer: Timer?

    func start() {
        isAvailable = bridge.isLoaded
        guard isAvailable else { return }

        bridge.onNowPlayingInfoChanged = { [weak self] info in
            DispatchQueue.main.async { self?.info = info }
        }
        bridge.requestNowPlayingInfo()

        refreshTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            self?.bridge.requestNowPlayingInfo()
        }
    }

    func stop() {
        refreshTimer?.invalidate()
        refreshTimer = nil
    }

    func togglePlayPause() { bridge.send(.togglePlayPause) }
    func next() { bridge.send(.nextTrack) }
    func previous() { bridge.send(.previousTrack) }
}

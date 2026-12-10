import Foundation
import SonusCore

/// Saves and restores ``PlaybackSession`` so Sonus reopens on the song you left.
enum PlaybackSessionStore {
    private static var fileURL: URL {
        AppPaths.applicationSupportDirectory.appendingPathComponent("playback-session.json")
    }

    static func load() -> PlaybackSession? {
        (try? Data(contentsOf: fileURL)).flatMap(PlaybackSession.decode)
    }

    /// Writes the session, or with nil removes the file.
    static func save(_ session: PlaybackSession?) {
        guard let data = session?.encoded() else {
            try? FileManager.default.removeItem(at: fileURL)
            return
        }
        try? data.write(to: fileURL, options: .atomic)
    }

    @MainActor
    static func capture(player: AudioPlayerManager, context: PlayContext) -> PlaybackSession? {
        guard let song = player.currentSong else { return nil }
        return PlaybackSession(
            songID: song.id, position: player.currentTime, queueIDs: player.activeQueue.map(\.id),
            repeatMode: player.repeatMode.rawValue, contextID: context.id, contextName: context.name,
            contextPlaylistID: context.playlistID, contextIsShuffled: context.isShuffled
        )
    }

    /// Reopens the saved session paused. Does nothing if something is already loaded.
    @MainActor
    static func restore(player: AudioPlayerManager, shell: ShellState, songs: [Song]) {
        guard player.currentSong == nil else { return }
        let byID = Dictionary(songs.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        guard let session = load()?.resolved(available: Set(byID.keys), duration: { byID[$0]?.duration ?? 0 }),
              let song = byID[session.songID] else { return }
        player.restore(
            queue: session.queueIDs.compactMap { byID[$0] }, song: song, at: session.position,
            repeatMode: RepeatMode(rawValue: session.repeatMode) ?? .off
        )
        shell.restoreContext(PlayContext(
            id: session.contextID, name: session.contextName,
            playlistID: session.contextPlaylistID, isShuffled: session.contextIsShuffled
        ))
    }
}

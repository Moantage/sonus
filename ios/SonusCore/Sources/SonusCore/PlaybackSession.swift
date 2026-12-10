import Foundation

/// What Sonus remembers between launches so it can reopen paused on the same song, second and queue.
public struct PlaybackSession: Codable, Equatable, Sendable {
    public var songID: UUID
    public var position: Double
    /// In play order (already shuffled if the queue was).
    public var queueIDs: [UUID]
    /// `RepeatMode.rawValue` from the app.
    public var repeatMode: String
    public var contextID: String
    public var contextName: String
    public var contextPlaylistID: UUID?
    public var contextIsShuffled: Bool

    public init(
        songID: UUID, position: Double, queueIDs: [UUID], repeatMode: String,
        contextID: String, contextName: String, contextPlaylistID: UUID?, contextIsShuffled: Bool
    ) {
        self.songID = songID
        self.position = position
        self.queueIDs = queueIDs
        self.repeatMode = repeatMode
        self.contextID = contextID
        self.contextName = contextName
        self.contextPlaylistID = contextPlaylistID
        self.contextIsShuffled = contextIsShuffled
    }

    /// Fits the session to today's library: nil if the song is gone, deleted songs leave the queue,
    /// and the position stays inside the song.
    public func resolved(available: Set<UUID>, duration: (UUID) -> Double) -> PlaybackSession? {
        guard available.contains(songID) else { return nil }
        var session = self
        session.queueIDs = queueIDs.filter(available.contains)
        if !session.queueIDs.contains(songID) { session.queueIDs = [songID] }
        session.position = min(max(position, 0), max(duration(songID) - 1, 0))
        return session
    }

    public static func decode(_ data: Data) -> PlaybackSession? {
        try? JSONDecoder().decode(PlaybackSession.self, from: data)
    }

    public func encoded() -> Data? { try? JSONEncoder().encode(self) }
}

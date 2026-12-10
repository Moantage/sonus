import Foundation
import Testing
@testable import SonusCore

@Suite("Playback session")
struct PlaybackSessionTests {
    let one = UUID(), two = UUID(), three = UUID()

    func session(song: UUID, queue: [UUID], position: Double = 10) -> PlaybackSession {
        PlaybackSession(
            songID: song, position: position, queueIDs: queue, repeatMode: "off",
            contextID: "all", contextName: "Your Library", contextPlaylistID: nil, contextIsShuffled: false
        )
    }

    @Test("Encoding then decoding gives the same session")
    func roundTrip() throws {
        let original = PlaybackSession(
            songID: one, position: 42.5, queueIDs: [one, two], repeatMode: "one",
            contextID: "playlist:x", contextName: "Mix", contextPlaylistID: three, contextIsShuffled: true
        )
        #expect(PlaybackSession.decode(try #require(original.encoded())) == original)
    }

    @Test("Corrupt or empty data is no session")
    func corruptDataIsNil() {
        #expect(PlaybackSession.decode(Data("{".utf8)) == nil)
        #expect(PlaybackSession.decode(Data()) == nil)
    }

    @Test("A song that is gone resolves to nothing")
    func missingSongResolvesToNil() {
        #expect(session(song: one, queue: [one, two]).resolved(available: [two], duration: { _ in 100 }) == nil)
    }

    @Test("Deleted songs drop out of the queue, the rest keep their order")
    func deletedQueueSongsAreDropped() {
        let resolved = session(song: three, queue: [one, two, three]).resolved(available: [one, three], duration: { _ in 100 })
        #expect(resolved?.queueIDs == [one, three])
    }

    @Test("A saved song missing from its queue becomes the whole queue")
    func songMissingFromQueueBecomesWholeQueue() {
        let resolved = session(song: two, queue: [one]).resolved(available: [one, two], duration: { _ in 100 })
        #expect(resolved?.queueIDs == [two])
    }

    @Test("The position stays inside the song")
    func positionIsClamped() {
        func position(_ value: Double, duration: Double) -> Double? {
            session(song: one, queue: [one], position: value).resolved(available: [one], duration: { _ in duration })?.position
        }
        #expect(position(500, duration: 200) == 199)
        #expect(position(-3, duration: 200) == 0)
        #expect(position(50, duration: 0) == 0)
    }
}

# Instant Resume Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Opening Sonus shows the last song in the mini player, paused at the saved second with its queue, already prepared so Play is instant.

**Architecture:** A platform-free `PlaybackSession` value (SonusCore, tested on Linux) holds what to remember and knows how to resolve itself against the current library. A thin app-side `PlaybackSessionStore` reads/writes it as JSON. `ContentView` saves on the moments that matter and restores once at launch through one new `AudioPlayerManager.restore(...)` method. The Keychain "last played" code is deleted.

**Tech Stack:** Swift 6 / SwiftUI, iOS 15+ deployment, Swift Testing in SonusCore, SwiftLint `--strict`.

**Spec:** `docs/superpowers/specs/2026-12-10-instant-resume-design.md`

## Global Constraints

- Never auto-play at launch. Restore is always paused.
- Net code growth for the whole project under +120 lines (app + SonusCore, tests excluded). Report added/removed.
- `AudioPlayerManager.swift` must stay ≤ 500 lines (SwiftLint file_length, `--strict`). Delete before adding.
- SonusCore must not import UIKit, SwiftUI or AVFoundation (Linux CI).
- No new SwiftLint warnings; do not regenerate `.swiftlint-baseline.json`; no `swiftlint:disable`.
- Haptics: already present (play/pause `.light/.medium`, skip `.medium/.selection`, scrub `.soft`, tabs `.selection`). **No haptic work in this plan** — the spec's haptic goal is already met.
- Do not commit; the auditor commits.

## Review Focus

1. Saved song was deleted / its source removed since last run → restore nothing, no crash, no stale mini player.
2. Some queue songs deleted → queue keeps the survivors in order; index points at the saved song.
3. Saved position beyond the song's duration or negative → clamp to `0...max(duration - 1, 0)`.
4. Corrupt or empty session file → treated as "no session", file ignored.
5. Seeking a streamed item before it is ready → position still lands (verified in simulator by the auditor).

Tests for 1–4 live in Task 1. 5 is the auditor's simulator check.

---

### Task 1: `PlaybackSession` in SonusCore

**Files:**
- Create: `ios/SonusCore/Sources/SonusCore/PlaybackSession.swift`
- Test: `ios/SonusCore/Tests/SonusCoreTests/PlaybackSessionTests.swift`

**Interfaces — Produces:**
```swift
public struct PlaybackSession: Codable, Equatable, Sendable {
    public var songID: UUID
    public var position: Double          // seconds
    public var queueIDs: [UUID]          // in play order (already shuffled if shuffled)
    public var repeatMode: String        // RepeatMode.rawValue from the app
    public var contextID: String
    public var contextName: String
    public var contextPlaylistID: UUID?
    public var contextIsShuffled: Bool
    public init(...)                     // memberwise, all fields
    /// Drops queue IDs not in `available`; nil if `songID` is not available.
    /// Ensures `songID` is in the queue (queue becomes [songID] if it was missing).
    /// Clamps position to 0...max(duration - 1, 0) using `duration(songID)`.
    public func resolved(available: Set<UUID>, duration: (UUID) -> Double) -> PlaybackSession?
    public static func decode(_ data: Data) -> PlaybackSession?   // nil on any error
    public func encoded() -> Data?
}
```

- [ ] **Step 1: Write failing tests** (Swift Testing, `@Suite("Playback session")`):
  - `roundTrip`: encode → decode equals original.
  - `corruptDataIsNil`: `decode(Data("{".utf8))` and `decode(Data())` are nil.
  - `missingSongResolvesToNil`: songID not in available → nil.
  - `deletedQueueSongsAreDropped`: queue [a,b,c], available {a,c}, songID c → queueIDs [a,c].
  - `songMissingFromQueueBecomesWholeQueue`: queue [a], songID b available → queueIDs [b].
  - `positionIsClamped`: position 500, duration 200 → 199; position -3 → 0; duration 0 → 0.
- [ ] **Step 2:** `cd ios/SonusCore && swift test --filter PlaybackSession` → FAIL (type missing).
- [ ] **Step 3:** Implement. JSON via `JSONEncoder`/`JSONDecoder`, `Foundation` only.
- [ ] **Step 4:** `swift test` → all pass (previous count + 6).

### Task 2: Store, restore and save in the app

**Files:**
- Create: `ios/MP3Player/PlaybackSessionStore.swift`
- Modify: `ios/MP3Player/AudioPlayerManager.swift` (remove Keychain last-played code; add `restore`)
- Modify: `ios/MP3Player/ContentView.swift` (restore once; save triggers)
- Modify: `ios/MP3Player/ShellState.swift` (let the context be restored)
- Modify: `ios/MP3Player/HomeView.swift` (drop the `lastPlayedSongID` fallback)
- Modify: `ios/MP3Player.xcodeproj/project.pbxproj` only if the target does not pick up new files automatically (check how existing files are listed).

**Interfaces — Consumes:** Task 1's `PlaybackSession`.
**Produces:**
```swift
enum PlaybackSessionStore {                  // ~30 lines
    static func load() -> PlaybackSession?   // reads AppPaths-style file "playback-session.json" in Application Support
    static func save(_ session: PlaybackSession?)  // atomic write; nil deletes the file
    @MainActor static func capture(player: AudioPlayerManager, context: PlayContext) -> PlaybackSession?
    @MainActor static func restore(player: AudioPlayerManager, shell: ShellState, songs: [Song])
}
// AudioPlayerManager
func restore(queue: [Song], song: Song, at position: TimeInterval, repeatMode: RepeatMode)
// sets activeQueue, repeatMode, calls load(song:shouldAutoPlay: false), then seek(to: position)
// ShellState
func restoreContext(_ context: PlayContext)  // sets playContext only (no playRequestCount bump)
```

- [ ] **Step 1: Delete** from `AudioPlayerManager.swift`: `KeychainKeys`, `lastPlayedSongID` (property + init read), `persistLastPlayedSongID` and its calls, and the `lastPlayedSongID` block in `syncLibrary`. Add one line in `init` that deletes the old Keychain item `"lastPlayedSongID"` (no migration — the auditor's call to save code). Remove `HomeView.jumpBackSong`'s `lastPlayedSongID` branch (restored `currentSong` covers it).
- [ ] **Step 2: Add** `restore(queue:song:at:repeatMode:)` as specified. Set `activeQueue` before `load` so `becomeCurrent` finds the index.
- [ ] **Step 3: Add** `PlaybackSessionStore`. `capture` returns nil when `player.currentSong` is nil. `restore` runs `load()?.resolved(available:duration:)` against `songs` (duration from `Song.duration`), maps IDs → songs, calls `player.restore`, then `shell.restoreContext`. Does nothing if `player.currentSong` is already set.
- [ ] **Step 4: Wire `ContentView`:** in the existing `.task`, call `PlaybackSessionStore.restore(...)` **before** `player.syncLibrary`. Save (`save(capture(...))`) on: `onChange(of: player.currentSong?.id)`, `onChange(of: player.isPlaying)`, `onChange(of: Int(player.currentTime) / 5)`, and `onChange(of: scenePhase)` when it becomes `.background`. Use the iOS 15-compatible `onChange` form already used in the file. Clearing: when `currentSong` becomes nil, `save(nil)`.
- [ ] **Step 5: Build** `xcodebuild -project ios/MP3Player.xcodeproj -scheme MP3Player -destination 'generic/platform=iOS Simulator' build` → BUILD SUCCEEDED. Then `swiftlint --strict` at repo root → 0 violations. `wc -l ios/MP3Player/AudioPlayerManager.swift` ≤ 500.
- [ ] **Step 6: Report** `git diff --stat` and net line change (excluding tests).

### Task 3: Human code guide (independent; parallel to Tasks 1–2)

**Files:**
- Create: `docs/docs/code-guide.md` (Docusaurus page; check `docs/sidebars.*` and add it under contributing if the sidebar is manual)

- [ ] **Step 1:** Read every file in `ios/MP3Player/` and `ios/SonusCore/Sources/SonusCore/`.
- [ ] **Step 2:** Write the guide for a human reader (owner, contributors), plain English, no jargon without explanation:
  - "The app in one minute": the five or six big parts and what each does.
  - "How a tap becomes sound": tap a song → `ShellState.play` → `AudioPlayerManager` → `QueuePlayerEngine` → `PlayerAssetFactory`/streaming → speakers; plus how a source becomes songs (`SourceStore` → loaders → `LibraryStore`). Mermaid diagrams are allowed (check docs config supports mermaid; otherwise text arrows).
  - "File by file": a table per folder: file, lines, what it's for in one sentence, its key pieces (main types/functions/state) and why they exist. Not every function.
  - "Size": total lines for app and SonusCore, largest files, and the rule: before adding a function or stored property, check here whether something already does it; every PR updates this page.
  - Note that instant resume adds `PlaybackSession`/`PlaybackSessionStore` (describe as planned behaviour; the auditor reconciles after Task 2).
- [ ] **Step 3:** `npm run docs:build` at repo root → success.

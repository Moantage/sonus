# Instant resume — design

Date: 2026-12-10 · Status: approved by the owner 2026-12-10

## Why

Opening Sonus doesn't feel like opening a daily player. The app forgets where you were: it keeps
only the last song's ID (in the Keychain), not the position, queue or repeat mode. At launch
nothing is loaded, so the mini player at the bottom is hidden and the only Play button is the hero
card at the top of Home, out of thumb reach. Pressing it starts a cold stream from 0:00 while the
app may also be refreshing sources. By the peak-end rule, that first moment colours the whole
experience.

## Goals

- Open the app → your song is in the mini player at the bottom, paused at the second you left,
  artwork showing, with the same queue behind it.
- Tapping Play starts immediately (no visible buffering for the restored song in normal conditions).
- Haptics on play/pause, skip and while scrubbing.
- Add as little code as possible (see "Code budget").

## Non-goals

- Auto-playing on launch (ruled out: unprompted audio at the wrong moment).
- Syncing the session across devices.
- Tab transitions and any visual redesign (they belong to Rehashed Alpha).

## Approaches considered

- A. Restore paused, load on tap — simplest, but a streamed song still buffers after the tap.
- **B. Restore paused and prepare in the background — chosen by the owner.** Right after launch the
  player loads the song paused and seeks to the saved second, so Play is instant. Costs a small
  buffer of data for streamed songs, nothing for downloads.
- C. Auto-play on launch — rejected.

## Design

1. **One new small type, `PlaybackSession`** (~80 lines, own file): a `Codable` value with song ID,
   position (seconds), queue (song IDs in order), index, repeat mode, and the "playing from"
   context. It saves to a JSON file in Application Support and loads it synchronously at launch
   (a few KB; faster than the Keychain read it replaces).
2. **Saving:** on song change, pause, seek, every ~5 s while playing, and when the app goes to the
   background. Writes are cheap and atomic.
3. **Restoring:** once the library has loaded from disk (not after any network refresh), map the
   saved IDs to songs, drop ones that no longer exist, and call the existing
   `load(song:shouldAutoPlay: false)` with the saved queue, then seek to the saved second.
   If the song is gone, restore nothing.
4. **Migration:** read the old Keychain `lastPlayedSongID` once if no session file exists, then
   delete the Keychain item. `lastPlayedSongID` and `persistLastPlayedSongID` are removed.
5. **Haptics:** use the existing `.haptic(...)` helper in `Compat.swift`: light on play/pause and
   skip, selection ticks while scrubbing (throttled).
6. **Mini player:** no change needed — it appears because `currentSong` is set.

## Code budget

`AudioPlayerManager.swift` is at the 500-line SwiftLint limit, so the new logic lives in
`PlaybackSession.swift`; the manager only gains a few calls and loses the Keychain code. Target:
net under +120 lines for the whole project. The PR states lines added and removed.

## Prerequisite: the human code guide

Before this code, write the first version of a human-readable guide in the docs site's contributor
section: what each file is for in plain words, its key pieces and why they exist, how a tap turns
into sound, and the current line count. Each later change checks it first and updates it.

## Left to the builder

Exact save throttle, haptic intensities, file name of the session JSON, tests (SonusCore-style
Swift Testing where the logic is platform-free; the encode/decode and ID-mapping can live there).

## Verification

Simulator: play a streamed and a downloaded song from a playlist, stop mid-song, kill the app,
relaunch → mini player shows the right song and second, Play starts without buffering, next song
follows the queue. swift test, swiftlint --strict, docs build.

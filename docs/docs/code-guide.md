---
title: Code guide
description: A plain-English map of the Sonus code. Check it before adding anything, and update it in every pull request.
---

# Code guide

This page is a map of the Sonus code, written for people, not for tools. It tells you what each
file is for, which few pieces inside it matter, and why they exist. It does not list every
function. For those, open the file.

**Why it exists.** An app grows quietly. Every new function and variable is one more thing to read
and keep working. So before you add anything, look here first. Something may already do the job.
If so, reuse it. If something is no longer needed, deleting it is a good change too.

**How to read it.** A few words you will meet:

- **View**: a screen, or a piece of a screen, written in SwiftUI (Apple's way of describing
  screens in code).
- **Store / manager**: an object that owns some data or a job (the library, the player, the
  downloads) and tells the screens when it changes.
- **SonusCore**: a separate Swift package inside the repo. It holds logic that does not touch the
  screen or the audio hardware, so it can be built and tested on Linux in CI.
- **Source**: a place music comes from (a Sonus Manifest, a GitHub repository or an OpenSubsonic
  server).
- **Streaming**: playing a song while it downloads, instead of waiting for the whole file.

Line counts below were taken on 10 December 2026, after instant resume.

## The app in one minute

Sonus plays music from places the user already owns. There are six big parts.

1. **Screens.** Home, Search, Your Library, the mini player, the full Now Playing screen, Profile
   and the sign-in flow. They only show things and forward taps.
2. **The library.** `LibraryStore` holds every song and playlist, and saves them to disk. It is the
   list that every screen reads.
3. **Sources.** `SourceStore` remembers which sources the user added and where their passwords
   live. It asks loaders in SonusCore to list a source, then hands the result to the library.
4. **The player.** `AudioPlayerManager` knows which song is playing and what comes next.
   `QueuePlayerEngine` is the thin layer over Apple's audio player. `StreamingAssets.swift` turns a
   song into something Apple's player can play, from a local file or from the internet.
5. **Downloads.** `DownloadManager` saves songs to the phone so they play offline, even when the
   app is in the background.
6. **Accounts and sync.** `AuthenticationManager` signs the user in with Firebase.
   `LibrarySyncService` copies the song list and playlists (not the audio) to Firestore, so a
   second device sees them.

`ShellState` sits in the middle of the screens. It remembers which tab is open, whether the big
player is expanded, and what list the current song was started from.

## How a tap becomes sound

The user taps a song in a list. This is what happens, in order.

```text
Tap on a song row (SongList / SongCollectionView / HomeView)
   |
   v
ShellState.play(song, in: queue, context:, player:)
   |  Same song, same list, paused?  ->  just resume.
   |  Otherwise:
   v
AudioPlayerManager.play(song:in:)      stores the queue and the position in it
   |
   v
AudioPlayerManager.load(song:shouldAutoPlay:)
   |
   v
PlayerAssetFactory.asset(for: song)    (StreamingAssets.swift)
   |  Asks Song.playbackRoute (which uses PlaybackRouter in SonusCore):
   |     file on the phone?  -> play that file
   |     otherwise a URL?    -> stream it
   |     neither?            -> a readable error
   |  Streaming through a source with a password goes through
   |  AuthorizedResourceLoader, which sends the secret only to allowed hosts
   |  using StreamingHTTPClient (SonusCore).
   v
SonusPlayerItem  ->  QueuePlayerEngine.replace(with:)   (Apple's AVQueuePlayer)
   |
   v
engine.play(rate:)  ->  the speaker
```

While the song plays:

- The engine reports the position twice a second. `AudioPlayerManager` copies it into
  `currentTime`, and the scrubber and mini player redraw.
- `AudioPlayerManager` also tells the lock screen (`NowPlayingCenter`) what is playing.
- The engine keeps the next song ready in the background (`refreshUpcomingItem`), so streams
  start without a gap.
- When a song ends, `handleFinish` / `handleAdvance` pick the next one, honouring the repeat mode.

The same engine also loads a song paused (`shouldAutoPlay: false`). Instant resume (below) uses
that.

### How a music source becomes songs

```text
User adds a source in Profile (MusicSourcesViews.swift)
   |
   v
SourceStore.addManifestSource / addGitHubSource / addOpenSubsonicSource
   |  saves the source in sources.json; saves any token in the Keychain
   v
A loader in SonusCore lists the source:
   ManifestLoader        (a sonus.json file; checked by ManifestValidator)
   GitHubLibraryLoader   (a repository's files)
   OpenSubsonicLoader    (Navidrome, Gonic, Ampache, ...)
   |  each returns a LoadedLibrary: a list of RemoteTrack values
   v
LibraryStore.applySourceLibrary(_:from:)
   |  SourceMergePlanner (SonusCore) decides what to add, update or remove,
   |  keeping downloaded files and the user's playlists intact
   v
LibraryStore.songs changes  ->  every screen updates
```

At launch, `SourceStore.refreshStaleSources` quietly re-lists any source not refreshed in the last
12 hours.

### How Sonus remembers where you were

Opening the app shows the last song in the mini player, paused at the second you left it, with the
same queue behind it. It is already loaded, so Play starts at once.

```text
While you listen, ContentView saves a PlaybackSession when the song changes, when you pause or
play, every 5 seconds, and when the app goes to the background
   |  PlaybackSessionStore.capture -> save  (playback-session.json in Application Support)
   v
Next launch: ContentView's first task
   |  PlaybackSessionStore.restore
   |  PlaybackSession.resolved drops songs that no longer exist and keeps the second inside the song
   v
AudioPlayerManager.restore loads the song paused and seeks to the saved second
ShellState.restoreContext puts back "Playing from <playlist>"
```

It never starts playing by itself.

## File by file

Lines are from `wc -l`. "Key pieces" are the few things worth knowing, not everything.

### The app: `ios/MP3Player/`

#### Playback

| File | Lines | What it is for | Key pieces and why |
|---|---:|---|---|
| `AudioPlayerManager.swift` | 488 | The brain of playback: current song, queue, play, pause, next, repeat, speed, sleep timer. | `play(song:in:)` starts a song. `load(song:shouldAutoPlay:)` prepares one. `restore(queue:song:at:repeatMode:)` reopens the saved session paused. `currentSong`, `isPlaying`, `currentTime` feed every player screen. Close to the 500-line lint limit, so new logic goes elsewhere. |
| `PlaybackSessionStore.swift` | 49 | Saves and restores where you were. | `capture` reads the player, `save` writes `playback-session.json`, `restore` runs once at launch. |
| `QueuePlayerEngine.swift` | 261 | A thin wrapper over Apple's `AVQueuePlayer`. | Holds the current song plus one preloaded next song. Turns Apple's many callbacks into six events (`Events`). `SonusPlayerItem` ties a player item to a song ID. |
| `StreamingAssets.swift` | 224 | Turns a `Song` into something Apple's player can play. | `PlayerAssetFactory.asset(for:)` picks file or stream. `AuthorizedResourceLoader` fetches byte ranges itself so secret tokens reach only allowed hosts. `PlaybackErrorText` writes readable errors. |
| `AudioSessionController.swift` | 79 | The app's audio session. | Sets the "playback" category so music continues in the background, handles interruptions (calls) and unplugged headphones. |
| `NowPlayingCenter.swift` | 86 | Lock screen, Control Center and headphone buttons. | Publishes the title and artwork, and registers the remote commands (play, next, scrub). |
| `TrackTags.swift` | 161 | Reads a song's own tags (title, artist, album, cover). | `TrackTags.read` reads them. `ArtworkCache` stores covers on disk. `TrackTagEnricher` fills in missing data in the background. |

#### Library, sources and downloads

| File | Lines | What it is for | Key pieces and why |
|---|---:|---|---|
| `Models.swift` | 198 | The core data types. | `Song`, `Playlist`, `RepeatMode`, `LibrarySnapshot` (what gets synced) and `AppPaths` (where files live). `Song.playbackRoute` decides file vs stream. |
| `LibraryStore.swift` | 428 | Owns the songs and playlists and saves them. | `songs`, `playlists`. `importFiles`, playlist add/remove/delete. `applySourceLibrary` merges a source's tracks. `mergeRemoteSnapshot` takes synced data. |
| `SourceStore.swift` | 316 | Owns the list of music sources and their secrets. | `addManifestSource`, `addGitHubSource`, `addOpenSubsonicSource`, `refresh`, `refreshStaleSources`. `authorization(for:)` builds the secret to send, from the Keychain. |
| `DownloadManager.swift` | 232 | Saves songs for offline play. | `download`, `cancel`, `removeDownload`, and per-song `states` with progress. |
| `BackgroundDownloadSession.swift` | 209 | The iOS background download session under `DownloadManager`. | Downloads keep going when the app is closed. `DownloadTicket` remembers what each task was for. Checks the file's SHA-256 when the source gives one. |
| `AppDelegate+BackgroundDownloads.swift` | 13 | Lets iOS wake the app when background downloads finish. | One callback. |
| `LibrarySyncService.swift` | 87 | Copies the library list (not audio) to and from Firestore. | `push` and `pull` of a `LibrarySnapshot`. |
| `FirestoreService.swift` | 161 | Reads and writes user profiles in Firestore. | `UserRepository`. |
| `KeychainManager.swift` | 82 | Stores small secrets in the iOS Keychain. | Source tokens and passwords live here and nowhere else. |

#### Accounts

| File | Lines | What it is for | Key pieces and why |
|---|---:|---|---|
| `AuthenticationManager.swift` | 451 | Sign in, sign up, sign out and account deletion. | Email, Google, Apple and phone sign-in; current user and state. |
| `UserModels.swift` | 89 | Account types. | `User`, `AuthenticationState`, `AuthenticationError`. |
| `FirebaseBootstrap.swift` | 53 | Starts Firebase. | Uses the real config, or a stand-in in DEBUG builds without one. |
| `ConsentView.swift` | 209 | The terms and privacy agreement screen. | `ConsentConfig.currentVersion`; bump it when the terms change. |
| `LoginView.swift` | 406 | The sign-in screen. | `LoginView`, plus the email and phone sheets. |
| `ChangePasswordSheet.swift` | 86 | Change or first-set a password. | One sheet. |
| `OnboardingView.swift` | 120 | Three intro pages, shown once. | One view. |

#### App shell and navigation

| File | Lines | What it is for | Key pieces and why |
|---|---:|---|---|
| `MP3PlayerApp.swift` | 140 | The entry point. Creates the stores and picks the first screen. | `MP3PlayerApp` builds `LibraryStore`, `AudioPlayerManager`, `DownloadManager` and others, and chooses onboarding, login or the app. `AppDelegate` handles Firebase and sign-in callbacks. |
| `ContentView.swift` | 290 | The signed-in shell: three tabs, mini player and full player. | `EmberTabBar`, `ToastView`. Keeps the player in sync with the library, restores the last session at launch and saves it as you listen. |
| `ShellState.swift` | 262 | What the screens remember. | Selected tab, navigation paths, whether the player is expanded. `play`, `playCollection`, `shufflePlay` are the tap entry points. `PlayContext` says which list the song came from; `restoreContext` puts it back at launch. |
| `TabHeader.swift` | 112 | The top bar of every tab. | Avatar, title, buttons. `LibrarySearch` filters songs by text. |

#### Screens

| File | Lines | What it is for | Key pieces and why |
|---|---:|---|---|
| `HomeView.swift` | 491 | Home tab. | Hero card (resume or shuffle), shortcut tiles, recent songs, playlists. |
| `SearchView.swift` | 169 | Search tab. | Search field, browse tiles when empty. |
| `LibraryView.swift` | 316 | Your Library tab. | Collections and playlists with filter pills. |
| `SongCollectionView.swift` | 405 | A playlist or collection page. | Header, big play button, download toggle; `AddSongsSheet`. |
| `SongList.swift` | 356 | Reusable song rows and the "..." actions sheet. | `SongRow`, `SongList`, `SongActionsSheet`. Reuse these instead of making new rows. |
| `CreatePlaylistView.swift` | 88 | The "name your playlist" flow. | One view. |
| `MiniPlayerView.swift` | 174 | The small player above the tab bar. | Shows only when a song is loaded. `PlayerGeometry` helps it grow into the big player. |
| `NowPlayingView.swift` | 337 | The full-screen player. | Artwork, scrubber, transport, drag-down to close. |
| `PlayerTransport.swift` | 164 | The buttons row in Now Playing. | Previous, play/pause, next, repeat. `UpNextBar`. |
| `PlayerComponents.swift` | 181 | Pieces of the player. | `PlaybackScrubber`, `RoutePickerButton` (AirPlay), `QueueSheet`. |
| `AdvancedControlsSheet.swift` | 143 | Speed, 15-second skips, sleep timer. | One sheet. |
| `AmbientArtworkBackdrop.swift` | 109 | The blurred, moving artwork behind Now Playing. | One view. |
| `ProfileView.swift` | 334 | Profile and settings. | Banner, playback settings, music sources, account. |
| `ProfileBanners.swift` | 113 | Profile header banners. | `ProfileBanner`, `BannerPickerSheet`. |
| `MusicSourcesViews.swift` | 187 | Add and manage music sources. | `ConnectServerSheet`, `MusicSourcesSection`. |
| `SettingsRows.swift` | 91 | Building blocks for settings screens. | `SettingsSection`, `SettingsRow`. |

#### Look and compatibility

| File | Lines | What it is for | Key pieces and why |
|---|---:|---|---|
| `Theme.swift` | 432 | The Ember look in one place. | Colours, fonts, spacing, `PressableButtonStyle`, the logo marks. Use these instead of raw values. |
| `Artwork.swift` | 391 | Cover art and generated covers. | `SongArtwork`, `GenerativeCover`, `CollectionArtwork`, `EqualizerBars`, `ArtworkPalette` (tints from artwork). |
| `Compat.swift` | 493 | Support for iOS 15 (the iPod touch 7th generation). | One modifier per feature that uses the new API when present and an older one otherwise. Includes `Haptic` and the `.haptic(...)` helper. Can shrink when the minimum iOS rises. |
| `DeviceProfile.swift` | 141 | What the app runs on. | Detects small screens and old hardware; `LaunchFlags` for DEBUG testing. |

#### Debug only

| File | Lines | What it is for | Key pieces and why |
|---|---:|---|---|
| `DebugLaunchHooks.swift` | 82 | DEBUG launch arguments to add sources quickly. | Not in release builds. |
| `UIReviewScreen.swift` | 54 | DEBUG launch argument to open one screen for visual review. | Not in release builds. |

### The shared package: `ios/SonusCore/Sources/SonusCore/`

No UIKit, SwiftUI or AVFoundation here. Everything is covered by tests that run on Linux.

| File | Lines | What it is for | Key pieces and why |
|---|---:|---|---|
| `MusicSource.swift` | 139 | What a source is. | `MusicSource` (kind, URL, name, credential key) and `SourceList`, saved as `sources.json`. |
| `SonusManifest.swift` | 166 | The Sonus Manifest file as a Swift type. | Matches `spec/schemas/manifest.schema.json`. |
| `ManifestValidator.swift` | 199 | Checks a manifest against the spec's rules. | `ManifestIssue`, `ManifestValidator`, and `NetworkPolicy`: https anywhere, plain http only on the local network. |
| `ManifestLoader.swift` | 112 | Downloads and reads a manifest source. | `ManifestLoader.load`; `SourceLoadError` holds the reasons a source can fail. |
| `GitHubLibraryLoader.swift` | 219 | Lists a GitHub repository as a library. | Finds audio files in the repo tree. |
| `GitHubModels.swift` | 197 | GitHub API response types. | `GitTree`, `LFSPointer`, `GitHubAPIError`. |
| `GitHubRepository.swift` | 195 | A GitHub repo as a source. | Checks the owner, name, branch and subfolder; `parse` reads `owner/repo[/folder][@branch]`; builds API endpoints. |
| `OpenSubsonic.swift` | 290 | OpenSubsonic types and login. | Credentials, endpoints, and the response shapes. |
| `OpenSubsonicLoader.swift` | 205 | Lists an OpenSubsonic server as a library. | `ping` checks the sign-in, `getAlbumList2` pages through every album, `getAlbum` lists each album's songs a few at a time. |
| `MD5.swift` | 97 | MD5, only because Subsonic's login needs it. | Not used for anything else. |
| `RemoteTrack.swift` | 154 | A track as a source describes it. | `RemoteTrack`, `LoadedLibrary`, `ManifestLibraryMapper`, `TrackDetails`. |
| `SourceMerge.swift` | 96 | Decides how a refresh changes the library. | `SourceMergePlanner.plan` returns add, update and remove lists. |
| `AudioFiles.swift` | 187 | Audio formats and the file-or-stream decision. | `AudioFileType`, `PlaybackRouter.route`, `TrackTitleCleaner`. |
| `RequestAuthorization.swift` | 197 | A secret plus the only hosts allowed to get it. | Redacts itself when printed. `RedirectPolicy` strips it on redirects to other hosts. |
| `StreamingHTTPClient.swift` | 396 | The app's own HTTP client for ranged reads. | Used for listing sources and for streaming. |
| `HTTPRange.swift` | 143 | Byte ranges. | `ByteRange`, `ContentRange`, `RangedRequest`. |
| `StreamingErrorMessages.swift` | 83 | Turns network errors into plain sentences. | `StreamingErrorMessages`. |
| `LaunchArguments.swift` | 15 | Reads `-Name value` launch arguments. | Used by the DEBUG hooks. |
| `PlaybackSession.swift` | 46 | What Sonus remembers between launches. | Song, second, queue, repeat mode and "playing from". `resolved` fits it to today's library. |

## Size

| Area | Files | Lines |
|---|---:|---:|
| App (`ios/MP3Player/`) | 49 | 10,543 |
| SonusCore (`ios/SonusCore/Sources/SonusCore/`) | 19 | 3,136 |
| Total | 68 | 13,679 |

Largest files: `HomeView.swift` (491), `AudioPlayerManager.swift` (488), `Compat.swift` (493),
`AuthenticationManager.swift` (451), `Theme.swift` (432), `LibraryStore.swift` (428),
`LoginView.swift` (406), `SongCollectionView.swift` (405), `StreamingHTTPClient.swift` (396).

### The rule for adding code

1. **Check this guide first.** Does a file, type or function here already do it? Reuse it.
2. **Prefer reuse or deletion** over new code. Removing dead code counts as progress.
3. Put platform-free logic in SonusCore with tests. Do not grow files at the limit
   (`AudioPlayerManager.swift` is close to the 500-line lint limit).
4. **Every pull request updates this page** (new files, changed purposes, new line counts) and
   states in its description how many lines it added and removed.

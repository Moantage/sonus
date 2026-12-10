# Changelog

Every change merged into `main`, newest first. Each entry has a date, a title and a description.

## 2026-12-10 — The gold Sonus icon everywhere; build 8

- Songs without cover art now show the gold Sonus icon on the lock screen and in the Now Playing
  card in Notification Centre and Control Centre. They showed the old blue waveform image.
- The docs site's navbar logo and favicon are now the app icon, not the amber bars mark, so the
  privacy and terms pages opened from the app match the app. The README uses it too.
- No code changes: one image replaced, two SVGs swapped for PNGs.

## 2026-12-10 — Two tabs and a cleaner look; build 7

- The bottom bar is now **Home** and **Your Library**. Search opens from a magnifying-glass button
  at the top of both, with the keyboard already up. The old Search tab's browse tiles repeated what
  Home and Library show, so they're gone.
- The settings, search and add buttons at the top are now 44 × 44 pt, Apple's minimum tap size.
- A pass against the VectorLab UX rules removed AI-generated-looking details: amber glows behind
  play buttons, bouncy springs on buttons and icons, ALL-CAPS spaced labels ("PLAYING FROM",
  "UP NEXT", now sentence case), a 9 pt label, extra font weights (now regular, semibold and bold
  only), Spotify's own search placeholder, and filler copy under "Create playlist".
- Size: 42 lines of app code added, 165 removed (net -123); the app went from 8,305 to 8,182 lines.

## 2026-12-10 — Sonus works without an account

- Sonus now opens straight into your library, with or without internet. There is no sign-in,
  onboarding or consent screen, and no account to create.
- Firebase, Firestore, Google Sign-In and Sign in with Apple are gone from the app, which is much
  smaller: no Firestore, gRPC, abseil or OpenSSL frameworks (the debug build went from 33 MB to 6.6 MB).
- The Profile screen is now **Settings**: playback, music sources, and links to the privacy policy
  and terms. The avatar at the top left of every tab is a settings button. "Sync across devices"
  and "Delete account" are removed, since nothing is stored online.
- Your library, sources and downloads stay as they are for people who were signed in.
- The privacy manifest declares no collected data. The privacy policy and terms (version 2.0) say
  Sonus collects nothing and has no accounts. The `firebase/` folder stays in the repo but the app
  no longer uses it.
- Size: 34 lines of app code added, 2,272 removed (net -2,238); the app went from 10,543 to 8,305
  lines in 39 files. Docs: privacy, terms, README, contributing and the code guide updated.

## 2026-12-10 — Sonus reopens where you left off

- Opening the app now shows the last song in the mini player, paused at the second you stopped,
  with the same queue and "Playing from" label. It is loaded in the background, so Play starts
  at once. Sonus never starts playing by itself.
- The session is saved when the song changes, on pause and play, every 5 seconds, and when the app
  goes to the background. Songs deleted since then are skipped.
- The old "last played song" entry in the Keychain is removed; a small `playback-session.json`
  file replaces it.
- New **Code guide** page in the docs: a plain-English map of every file, how a tap becomes sound,
  and the line count. Every pull request updates it.
- Size: +91 lines of app and SonusCore code (+57 lines of tests); `AudioPlayerManager.swift` went
  from 500 to 488 lines.

## 2026-11-23 — Stream from OpenSubsonic servers (Navidrome, Gonic, Ampache)

- New **Music server** option under **Your Library → +**: enter a server address, username and
  password to add a Navidrome, Gonic, Ampache, Airsonic-Advanced or other Subsonic-compatible
  server. Its songs join the library, stream with seeking, and download for offline play like any
  other source.
- New **Music sources** section in Profile lists every source with its song count and last
  refresh, and lets you refresh or remove it. Removing a source removes its songs and downloads.
- Sign-in uses Subsonic token authentication: requests carry a salted MD5 token, never the
  password. The username and password live only in the Keychain. Stored stream URLs hold no
  credentials; `RequestAuthorization` now supports secrets in query parameters as well as headers,
  and adds the token only for the server's host over https (or plain http on the local network).
- Library listing: `ping`, then `getAlbumList2` pages of 500 albums and `getAlbum` for each, six at
  a time. Songs stream the original file (`format=raw`). Formats iOS can't play are requested as
  MP3, which the server transcodes. Albums that fail to load are skipped with a warning and tried
  again on the next refresh.
- Clear errors for a wrong password, servers that don't accept token sign-in (LDAP), addresses
  that aren't music servers, and plain `http` to internet hosts.
- SonusCore: `OpenSubsonicLoader`, `OpenSubsonicCredentials`, `OpenSubsonicEndpoints`, a portable
  MD5 (Linux has no CryptoKit), and tests against a local mock server.
- Downloads with a query token keep their resume data in memory only, like header secrets.
- Docs: the OpenSubsonic page now describes how to connect and which endpoints Sonus uses.
- Tested end to end with Navidrome 0.64.2 in Docker: sign-in, listing, MP3/FLAC streaming with
  byte ranges, OGG converted to MP3, cover art and wrong-password errors.

## 2026-11-16 — Sample tracks for app review and testers

- Three 20-second test tracks at `/samples/sonus-sample-{1,2,3}.mp3` on the docs site
  ("Morning Drone", "Evening Chord", "Night Hum"). They're synthesised sine-wave chords made with
  ffmpeg for this project, so anyone can download one in Safari and import it. The TestFlight
  review notes link to them.

## 2026-11-16 — Build 6 for TestFlight

- Build number 5 → 6. Build 6 is the first build with the real privacy policy and terms links and
  the account-deletion fix.
- Apple rejected build 4 for external testing with ITMS-91064 ("NSPrivacyTracking must be true if
  NSPrivacyTrackingDomains isn't empty"). The privacy manifests behind it came with the Google
  Mobile Ads and User Messaging Platform SDKs, which were removed in build 5. Every privacy
  manifest in the build now declares no tracking and no tracking domains.

## 2026-11-16 — Real privacy policy and terms; account deletion removes the synced library

- New full privacy policy at `/privacy` (replaces the short "Privacy and security" page) and new
  terms of use at `/terms` on the docs site. Both name the controller (Dhruva Bisht, trading as
  Novora Labs, Dublin, Ireland) and the contact address novoralabs+support@protonmail.com. The
  privacy page keeps the credential and networking commitments. Terms is added to the sidebar and
  footer.
- The app's Terms, Privacy Policy and contact links now point to these pages instead of
  `example.com` placeholders (`ConsentConfig`).
- Deleting an account now also deletes the synced library (`users/{uid}/library/snapshot`).
  Firestore doesn't delete sub-documents with their parent, so it used to stay behind. The
  consent screen's retention text says so.

## 2026-11-16 — Sonus is free for everyone: Premium, ads and tracking removed; build 5

- Every feature is free. Profile banners, high-quality audio and Sync across devices no longer
  need Premium. The Profile screen loses the Go Premium card, the Free plan badge and the locks;
  high-quality audio moves into the Playback section, and the banner and sync rows sit in a new
  "Profile and sync" section.
- No ads: the Google Mobile Ads SDK, the app-open and interstitial ads, the AdMob IDs and the
  App Tracking Transparency prompt are gone. `PrivacyInfo.xcprivacy` now declares no tracking and
  no purchase, device-ID or advertising data; it adds "other user content" for library sync.
- No purchases: StoreKit, the paywall, the `.storekit` test file and the App Store
  server-notification Cloud Functions are removed. Firebase keeps only the Firestore rules.
- The consent screen's privacy text no longer mentions ads or plans, and its version moves from
  1.0 to 1.1, so existing users accept it once more.
- The Firestore profile still writes `isPremium: false` on create because the deployed rules
  require it; the app never reads it.
- Build number 4 → 5 for the next TestFlight upload.

## 2026-11-09 — Sonus runs on iOS 15 and the iPod touch (7th generation); build 4

- The app now installs on iOS 15. `IPHONEOS_DEPLOYMENT_TARGET` goes from 17.0 to 15.0 and
  SonusCore from `.iOS(.v17)` to `.iOS(.v15)`. The iPod touch (7th generation) stops at iOS 15.8,
  so until now TestFlight wouldn't install Sonus on it.
- Every iOS 16/17-only API now has an iOS 15 path (`Compat.swift`):
  - Navigation: `NavigationStack` on iOS 16+, a stack-style `NavigationView` driven by the same
    route path on iOS 15. The tabs keep their own stacks; iOS 15 can't hide a `TabView`'s bar, so
    there the tabs are stacked and only the selected one is shown.
  - Sheets: detents, grabber, background and corner radius go through UIKit's sheet controller on
    iOS 15 (medium and large only).
  - Haptics fall back to UIKit feedback generators; symbol effects and content transitions are
    skipped on iOS 15; fonts use `Font.system(_:).weight(_:)`.
  - Playback speed sets `rate` after `play()` where `defaultRate` doesn't exist. On iOS 15 and 16
    streams whose MIME type needs overriding go through the resource loader, which reports the
    file type itself. Cover art clips instead of using `Path.intersection`.
- 4-inch screens (320 pt wide: the iPod touch, the first iPhone SE, zoomed displays) get a compact
  layout (`ScreenMetrics` in `DeviceProfile.swift`): a smaller transport row, which didn't fit
  before, plus smaller artwork, cards, tab bar, mini-player and pill buttons, and one step smaller
  hero titles. Larger screens are unchanged.
- On older hardware (any iOS 15 device, and the iPod touch) Now Playing and Home's hero card use
  gradients in the artwork's colour instead of re-blurring the artwork, so animations stay smooth
  on an A10.
- DEBUG only: `-SonusLegacyUI`, `-SonusCompactLayout` and `-SonusSimulateIPod` force the iOS 15
  paths and the 4-inch layout on a newer Simulator, `-SonusUIReviewScreen <screen>` opens a screen
  for screenshots, and `-SonusMuted` silences playback.
- `CURRENT_PROJECT_VERSION` goes to 4 for TestFlight.

## 2026-10-31 — Build 3 for TestFlight

- Raises `CURRENT_PROJECT_VERSION` from 2 to 3. TestFlight build 1.0 (3) was uploaded from `main`
  at 44f7e9c with this bump, signed with team P7S9BC8T7P (dhruvabisht.work@proton.me).
- This is the first TestFlight build with the owner's saxophone app icon (from #8). Testers who
  still see the old blue icon in notifications should delete the app and reinstall it, because
  iOS caches app icons.
- The next upload needs build 4.

## 2026-10-25 — Premium is a single €9.99 lifetime purchase

- Sonus stays free with ads. Premium is now one one-time purchase at €9.99. The €3/month
  subscription is gone.
- The product ID is now `com.novoralabs.mp3player.premium.lifetime`, matching the bundle ID. The
  old `com.dhruva…` IDs were never created in App Store Connect.
- The Buy button did nothing when the App Store returned no product, as in TestFlight before the
  product exists. The paywall now loads the product again when it opens, retries on tap, and
  explains what went wrong. It only shows a price that comes from the App Store.
- The paywall's legal text now describes a one-time purchase, not a subscription.
- Cloud Functions: purchase verification accepts only the new product ID, and its default bundle
  ID is fixed to `com.novoralabs.mp3player`. The old default didn't match the app.
- Already in TestFlight build 1.0 (2). This change reached the PR #10 branch after that PR had
  merged, so it lands in `main` here.

## 2026-10-24 — Fix "Audio session setup failed" on device; build 2

- Playback on a real iPhone showed "Audio session setup failed." and nothing played. The audio
  session asked for the `.allowAirPlay` and `.allowBluetoothA2DP` options with the `.playback`
  category. iOS only accepts those with `.playAndRecord`, so setting the category threw.
- The session now uses `.playback` with the long-form audio policy. That is Apple's setting for
  music apps, and it routes to AirPlay and Bluetooth by itself.
- Build number raised to 2 for the next TestFlight upload.

## 2026-10-24 — Sign with the Sonus team; Sign in with Apple entitlement

- The app is now signed by team P7S9BC8T7P, the paid team on the project's Apple ID
  (dhruvabisht.work@proton.me). It was signed by a free personal team, which can't publish to
  TestFlight or the App Store. Build 1.0 (1) has been uploaded to TestFlight from this setup.
- Added `MP3Player.entitlements` with the Sign in with Apple capability, so "Continue with Apple"
  works in TestFlight and App Store builds.

## 2026-10-24 — Ember redesign: generated covers, a living Now Playing, one-tap Shuffle

- **Every song has a cover.** Songs without artwork get one drawn from their ID: a two-tone
  gradient, soft light and a rings, waves, sunset or equaliser motif in one of eight Ember-family
  palettes. The same song always gets the same cover.
- **Now Playing comes alive.** The song's artwork glows behind the player as a blurred light that
  drifts while music plays and holds still when paused or with Reduce Motion on. Swipe the artwork
  left or right to skip, or double-tap it to play or pause. An "Up next" pill shows the next song
  and opens the queue. The scrubber thickens and glows while you drag it. Previous and Next bounce
  when tapped, and the header says "Shuffling from" after a shuffle.
- **Shuffle everywhere.** A Shuffle all button on Home and a Shuffle button on every collection
  and playlist page play the list in a random order.
- **Home leads with a hero card**: what's playing, what played last, or the newest song, set on its
  own blurred artwork with Play/Resume and Shuffle all. The top of Home takes on the featured song's
  colour, and a line under the greeting sums up the library.
- **Mini-player** is a lit floating pane with an amber progress line and a Next button.
- **Your Library** always shows Recently added (plus Downloaded when there are downloads) and ends
  with a Create playlist row, so it is never empty.
- Softer corners, one shared spring vocabulary (`Theme.Motion`), and tab icons that bounce on tap.

## 2026-10-24 — Full-screen ads replace banners; high-quality audio is Premium again

- Banner ads are gone from every screen. Free users now see one full-screen **app open** ad when
  Sonus launches, and one **interstitial** after every 20 minutes of listening, shown at the next
  song change (music pauses for the ad and resumes after). A Premium subscription or the lifetime
  purchase removes both. New build settings: `ADMOB_APP_OPEN_UNIT_ID`, `ADMOB_INTERSTITIAL_UNIT_ID`
  (Google test IDs by default); `ADMOB_BANNER_UNIT_ID` is no longer used.
- The App Tracking Transparency prompt now actually appears (it was requested from an app-delegate
  callback that SwiftUI never calls). It's asked once the signed-in app is on screen; that launch
  skips the app open ad.
- The launch screen is Ember graphite instead of white, and the app is named "Sonus" on the home
  screen and in system prompts (it said "MP3 Player").
- New app icon: the owner's amber saxophone "Sonus" artwork, at every size (flattened to an opaque
  image, as the App Store requires).
- Per the owner's decision, high-quality audio output is back behind Premium: Premium users get the
  toggle in Profile, everyone else sees a locked row that opens the paywall. The paywall lists it.
- Advanced playback controls (speed, 15-second skip, sleep timer) stay free.

## 2026-10-12 — Player reports streams that fail to load

When a stream couldn't load (the server is down, or the phone is offline and the song isn't
downloaded), the player kept showing the song as playing and no error appeared. `AVQueuePlayer`
drops a failed item from its queue, and the engine only listened for failures of the player's
current item. It now follows the item it's playing directly, so the failure reaches
`lastPlaybackError` ("Couldn't reach the music server…") and the play button returns. Waiting with
nothing to play no longer counts as playing.

## 2026-10-12 — Fix Firestore in emulator mode

In `-SonusFirebaseEmulator` mode, Firestore tried to reach the emulator over TLS and every read and
write failed. As a result, sign-in worked, but the profile and consent never saved and the consent
screen spun forever. Firebase 12's `useEmulator` only changes the host, so emulator mode now also
turns TLS off explicitly.

## 2026-10-12 — Firebase emulator mode for testing sign-in

- Debug builds launched with `-SonusFirebaseEmulator` use the Firebase Auth and Firestore emulators
  on the offline `demo-sonus` project instead of the real Firebase project. They need no
  `GoogleService-Info.plist`, and test accounts stay out of the production user database. Release
  builds are unchanged.
- `npm run emulators` starts the emulators, keeping their data in `firebase/emulator-data/`
  (gitignored). `npm run emulators:seed` creates test accounts from
  `firebase/emulator-seed.local.json` (gitignored) or the example file.
- Setup steps are in CONTRIBUTING.md.

## 2026-10-12 — Streaming engine with manifest and GitHub sources

Sonus can now stream and download music from the person's own sources, not just play imported
files.
- **Playback:** the player moves from `AVAudioPlayer` to `AVQueuePlayer`. Downloaded and imported
  songs play from the device; everything else streams, and the next song preloads so it starts
  without a gap. New buffering state, network errors in plain words, lock-screen info with artwork
  read from the file's tags. Speed, sleep timer, ±15 s skips, repeat, interruptions and background
  audio work as before.
- **Sources:** Sonus Manifest (`sonus.json`) and GitHub repositories. A source refresh updates
  songs in place by their stable IDs. GitHub repositories work with no setup: files are listed from
  the Git tree, titles are cleaned up until tags are read, and Git LFS files stream from the media
  host. A `sonus.json` in the repository is used when present. Private repositories work with a
  fine-grained token that stays in the Keychain and goes only to GitHub's API, raw and media hosts.
- **Authenticated streaming:** an `AVAssetResourceLoader` path makes ranged requests with the
  source's token, so seeking works on private sources. Sonus Server and private buckets can use it
  later.
- **Downloads:** offline downloads are free and run on a background `URLSession`. They report
  real progress, can be cancelled, resume where they stopped, and are checked against the source's
  SHA-256 when it publishes one.
- **Networking:** `NSAllowsLocalNetworking` and a local-network usage description, for servers on
  the home network. `NSAllowsArbitraryLoads` stays off; remote hosts must use https.
- **SonusCore:** source models, the merge planner, the stream-or-local decision, GitHub listing and
  LFS parsing, rate-limit handling, the ranged HTTP client and the token host policy, with Swift
  Testing tests against a local HTTP server.
- **Docs:** GitHub hosting (private repositories, tokens, limits) and which hosts receive a token.
## 2026-10-12 — Spotify-style shell in Ember (dark)

- Dark-only Ember theme (warm graphite, one amber accent, bold SF Pro, pill buttons and chips).
- New shell: Home / Search / Your Library tabs, avatar → Profile & settings, persistent mini-player
  (tap to expand, swipe to skip), and a Now Playing that grows out of it (drag down to dismiss,
  background tinted from the artwork, working queue, AirPlay picker).
- Tap a song to play it in place. New song rows with equaliser bars and a "⋯" bottom sheet
  (add to playlist, remove, download, delete). Library filter pills and playlist pages with a
  download toggle and a big play button. Full-screen "name your playlist" flow.
- Paywall: sources, streaming and downloads are free with an account; Premium is profile banners,
  sync across devices and ad-free listening. High-quality audio and playback controls are no
  longer gated (pending owner confirmation).
- DEBUG-only `-SonusUIReview` launch argument opens the shell without sign-in for UI review.

## 2026-10-11 — Xcode project uses a synced folder

`ios/MP3Player/` is now an Xcode synchronized folder: files added to it join the app target
automatically, without edits to `project.pbxproj`. Parallel branches and outside contributors no
longer conflict on the project file. Config, template and StoreKit files are excluded from the
app bundle, as before.

## 2026-10-11 — Sonus spec 1.0-draft, docs site and Linux CI/CD

Restructures the project as a monorepo and publishes the first draft of the open Sonus spec.
- **App:** the Xcode project moves to `ios/`. Real AdMob and Google Sign-In IDs now come from
  a gitignored `Secrets.xcconfig`; `Config.xcconfig` defaults to Google's public test IDs.
  Templates for `Secrets.xcconfig` and `GoogleService-Info.plist` are included.
- **Spec (`spec/`):** Sonus Manifest JSON Schema, Sonus Server API (OpenAPI 3.1) and example
  manifests, valid and invalid.
- **SonusCore (`ios/SonusCore`):** a Swift package with the manifest models, validation, URL
  resolution and the https-or-local-network rule, tested on Linux against the spec examples.
- **Docs (`docs/`):** a Docusaurus site whose API reference, schema and changelog are regenerated
  from `spec/` and this file on every build.
- **CI:** runs on Linux only — spec lint and examples, docs build, Swift tests, strict
  SwiftLint, and a changelog check. Merges to `main` go through a merge queue that batches PRs
  and only merges green results.
- **CD:** the docs site deploys to GitHub Pages after every merge to `main`.

## 2026-10-11 — Repository created

Sonus is now open source under the Apache-2.0 licence. This first commit adds the README, the
licence, the changelog and the `.gitignore` that keeps Firebase config, API keys and other secrets
out of the repository.

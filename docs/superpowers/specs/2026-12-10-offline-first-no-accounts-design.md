# Offline first: no accounts, no Firebase, no Google — design

Date: 2026-12-10 · Status: approach approved by the owner 2026-12-10 ("go with your suggestions")

## Why

Sonus is an offline player first. Today it can't be opened without onboarding, a Firebase sign-in
and a consent screen, so a new user with no internet can't play songs already on their phone. The
owner added Firebase and Google sign-in only to know how many people use the app and to keep a door
open to earning money. Neither needs an account, and the owner wants to be free of Google.

## Goals

- The app opens straight into the library on every launch, with or without internet.
- No Firebase, Firestore, Google Sign-In or Sign in with Apple code, packages or settings remain in
  the app. Faster launch (the Firestore/gRPC/abseil/OpenSSL frameworks go away) and a smaller app.
- Delete, don't rewrite: target is a large net reduction in lines.
- Privacy: the app collects no data. Privacy manifest, privacy page and terms say so.

## Non-goals (later, separate projects)

- Usage insights beyond App Store Connect (TelemetryDeck or self-hosted Aptabase if ever needed).
- Purchases (StoreKit, no account needed). Sync between devices (iCloud/CloudKit, no login screen).
- Easier importing (AirDrop, folders, the Files "Sonus" folder) — the next project.

## Approaches considered

- **Remove Firebase and Google entirely; App Store Connect analytics for usage — chosen.**
- Keep sign-in but make it optional — rejected: keeps Google, the heavy frameworks and ~1,600 lines
  for a feature the owner doesn't need now.
- Replace with Sign in with Apple + CloudKit now — rejected for now: sync isn't needed yet.

## Design

1. **App entry:** `MP3PlayerApp` shows `ContentView` directly. Onboarding, login, consent and the
   authenticating spinner go (the auditor's call: the onboarding was a wall shown before login).
2. **Delete:** `AuthenticationManager`, `LoginView`, `ChangePasswordSheet`, `ConsentView`,
   `FirestoreService`, `FirebaseBootstrap`, `LibrarySyncService`, `UserModels` (unless parts are
   used elsewhere), `ProfileBanners`, `OnboardingView`, `GoogleService-Info.example.plist`, and any
   code left with no caller (e.g. `LibraryStore.mergeRemoteSnapshot`). Keep `LibrarySnapshot`: it is
   the local library file format. Keep `KeychainManager`: source passwords use it.
3. **Profile becomes Settings:** no account header, name, banner, member since, password, phone,
   sign out, delete account or sync rows. It keeps music sources, playback and the other existing
   settings, plus privacy and terms links. The Home header's avatar becomes a plain settings button
   that opens it.
4. **Project settings:** remove the firebase-ios-sdk and GoogleSignIn-iOS packages; the Google URL
   scheme and `remote-notification` background mode from Info.plist; the Sign in with Apple
   entitlement; `GOOGLE_REVERSED_CLIENT_ID` from `Config.xcconfig` and `Secrets.example.xcconfig`.
   The privacy manifest declares no collected data (keep the required-reason API entries).
5. **Docs:** privacy page (no data collected; App Store analytics only for users who chose to share
   with developers), terms (no accounts), README and contributing (no Firebase setup or emulators),
   code guide, CHANGELOG.
6. **`firebase/` folder stays untouched.** The Firebase project is shared with the owner's Super
   Pixel Dash game, whose leaderboard rules live there.

## Owner actions after release (Claude can't do these)

- In the Firebase console, delete Sonus's Firestore data (user profiles and synced libraries) and
  Sonus's Auth users. Do not delete the project (Super Pixel Dash uses it).
- In App Store Connect, set the App Privacy label to "Data Not Collected".
- Google Cloud: remove the iOS OAuth client used for Google Sign-In if nothing else uses it.

## Verification

Fresh install on the simulator with networking available and with Wi-Fi off: opens straight to
Home, imports a file, plays, Settings shows sources and playback. Instant resume still works.
Build, CI lint, `swift test`, docs build. App bundle no longer contains the Firestore frameworks;
compare launch time with the previous build.

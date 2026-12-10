# Offline First (No Accounts) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Sonus opens straight into the library with no Firebase, Firestore, Google Sign-In or Sign in with Apple anywhere in the app.

**Architecture:** Pure removal. The app root renders `ContentView`; Profile becomes a settings screen. Nothing new is introduced except a settings button in the header.

**Tech Stack:** SwiftUI (iOS 15+), Xcode project with file-system-synchronized groups, Docusaurus docs.

**Spec:** `docs/superpowers/specs/2026-12-10-offline-first-no-accounts-design.md`

## Global Constraints

- Delete, don't rewrite. No new types, managers or abstractions. Net line change must be strongly negative.
- No `swiftlint:disable`, no baseline regeneration. CI lint: `swiftlint lint --strict --baseline .swiftlint-baseline.json` from the repo root → 0 violations.
- Do not touch `firebase/` (shared with another project) or SonusCore.
- Keep: `KeychainManager`, `LibrarySnapshot`, `SourceStore`, DEBUG launch hooks, `UIReviewScreen` (simplify only if they referenced auth).
- Do not commit. The auditor commits.

## Review Focus

1. Existing installs that were signed in: on update the app must open to their local library (library.json, sources, downloads untouched).
2. Keychain items left by Firebase/Google on old installs: harmless; do not add cleanup code.
3. Anything that read `authManager.currentUser` for display (greeting, initials) must still render with no user.
4. Package removal must also drop the `XCSwiftPackageProductDependency` entries, the frameworks build phase entries and `Package.resolved` pins, or Xcode will keep resolving them.
5. The `-SonusUIReview` path must keep working (it previously bypassed sign-in).

---

### Task 1: Remove accounts and Firebase from the app

**Files:** delete `AuthenticationManager.swift`, `LoginView.swift`, `ChangePasswordSheet.swift`, `ConsentView.swift`, `FirestoreService.swift`, `FirebaseBootstrap.swift`, `LibrarySyncService.swift`, `ProfileBanners.swift`, `OnboardingView.swift`, `GoogleService-Info.example.plist`, and `UserModels.swift` if nothing outside the deleted files uses it. Modify `MP3PlayerApp.swift`, `ProfileView.swift`, `TabHeader.swift`, `LibraryStore.swift`, `Info.plist`, `MP3Player.entitlements`, `Config.xcconfig`, `Secrets.example.xcconfig`, `PrivacyInfo.xcprivacy`, `MP3Player.xcodeproj/project.pbxproj`, `MP3Player.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved` (if present).

- [ ] **Step 1:** `MP3PlayerApp`: the `WindowGroup` shows `ContentView()` with the existing environment objects (minus auth/sync). Remove `AppDelegate`'s Firebase/Google/APNs methods; delete `AppDelegate` entirely if nothing remains (check `AppDelegate+BackgroundDownloads.swift` first — keep the delegate if background downloads need it). Remove `hasCompletedOnboarding`, `isUIReview` gating if it only existed to skip sign-in, and the `onOpenURL` Google handler.
- [ ] **Step 2:** `ProfileView` → settings: remove account header, banner, name editing, member since, password, phone, linked providers, sign out, delete account, library sync rows and their state. Keep music sources, playback/advanced settings and any other non-account rows; add "Privacy" and "Terms" rows linking to `https://moantage.github.io/sonus/privacy` and `/terms` if no such links exist. Title it "Settings".
- [ ] **Step 3:** `TabHeader`: replace the initials `AvatarView` with an icon button (SF Symbol `gearshape`, same 34 pt hit area, accessibility label "Settings") that opens the same screen the avatar opened.
- [ ] **Step 4:** Delete the files listed above and any function left without a caller (`LibraryStore.mergeRemoteSnapshot`, `currentSnapshot` if only sync used it, `AvatarView` if unused). Search for `Firebase`, `Firestore`, `GoogleSignIn`, `GIDSignIn`, `ASAuthorization`, `authManager`, `librarySync`, `currentUser`, `consent`, `onboarding` until nothing app-relevant remains.
- [ ] **Step 5:** Project settings as in the spec section 4. Remove both package references, their product dependencies and framework build-file entries from `project.pbxproj` (edit carefully; keep SonusCore). Remove the Firebase/Google pins from `Package.resolved`. `PrivacyInfo.xcprivacy`: `NSPrivacyCollectedDataTypes` becomes an empty array; `NSPrivacyTracking` false; keep accessed-API entries.
- [ ] **Step 6:** Build: `xcodebuild -project ios/MP3Player.xcodeproj -scheme "MP3 Player" -destination 'generic/platform=iOS Simulator' build` → BUILD SUCCEEDED. Lint (command above) → 0. `cd ios/SonusCore && swift test` → all pass. Confirm `Frameworks/` in the built `.app` no longer contains Firestore/grpc/absl/openssl.
- [ ] **Step 7:** Report `git diff --stat`, net lines, anything kept that the plan said to delete and why.

### Task 2: Docs (after Task 1, same agent)

**Files:** `docs/docs/privacy.md`, `docs/docs/terms.md`, `README.md`, `docs/docs/contributing.md`, `CONTRIBUTING.md` (if it has Firebase/emulator sections), `docs/docs/code-guide.md`, `CHANGELOG.md`.

- [ ] **Step 1:** Privacy page: Sonus collects no personal data and has no accounts; music, sources, passwords (Keychain) and settings stay on the device and go only to the sources the user adds; Apple may share anonymous App Store analytics with the developer for users who opted in to share with developers. Keep the page's existing structure, date it 10 December 2026.
- [ ] **Step 2:** Terms: remove account sections and wording; terms cover use of the app only.
- [ ] **Step 3:** README / contributing: remove Firebase setup, GoogleService-Info, Google client ID and emulator instructions for the app; mention `firebase/` is no longer used by the app.
- [ ] **Step 4:** Code guide: remove deleted files from the tables, update purposes of changed files, recount lines (`wc -l`), update totals and largest files.
- [ ] **Step 5:** CHANGELOG: new top entry `## 2026-12-10 — Sonus works without an account` describing the change for users and the line count.
- [ ] **Step 6:** `npm run docs:build` → success.

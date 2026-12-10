import SwiftUI

/// Settings, opened from the gear on any tab: playback, music sources and the legal pages.
struct ProfileView: View {
    @EnvironmentObject private var player: AudioPlayerManager
    @EnvironmentObject private var libraryStore: LibraryStore
    @EnvironmentObject private var shell: ShellState
    @Environment(\.openURL) private var openURL

    @State private var showPlaybackControls = false

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: ScreenMetrics.sectionSpacing) {
                playbackSection
                MusicSourcesSection()
                aboutSection
            }
            .padding(.horizontal, ScreenMetrics.pageMargin)
            .padding(.bottom, 32)
        }
        .background(Theme.backgroundBase)
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackground(Theme.backgroundBase)
        .sheet(isPresented: $showPlaybackControls) {
            AdvancedControlsSheet()
        }
    }
}

// MARK: - Sections

extension ProfileView {
    // MARK: - Playback

    private var playbackSection: some View {
        SettingsSection(title: "Playback") {
            SettingsRow(icon: "slider.horizontal.3", title: "Playback controls", detail: "Speed, skip and sleep timer") {
                showPlaybackControls = true
            }

            Toggle(isOn: Binding(
                get: { player.highQualityAudioEnabled },
                set: { player.setHighQualityAudio($0) }
            )) {
                SettingsLabel(icon: "waveform", title: "High-quality audio", detail: "Best output for AirPlay and Bluetooth")
            }
            .tint(Theme.accent)
            .frame(minHeight: 52)

            SettingsRow(icon: "arrow.down.circle", title: "Downloaded", detail: downloadsDetail) {
                shell.push(.collection(.downloaded))
            }
        }
    }

    private var downloadsDetail: String {
        let downloaded = libraryStore.songs.filter(\.isDownloadedLocally).count
        return downloaded == 1 ? "1 song on this device" : "\(downloaded) songs on this device"
    }

    // MARK: - About

    private var aboutSection: some View {
        SettingsSection(title: "About") {
            SettingsRow(icon: "hand.raised", title: "Privacy") { open("privacy") }
            SettingsRow(icon: "doc.text", title: "Terms") { open("terms") }
        }
    }

    private func open(_ page: String) {
        if let url = URL(string: "https://moantage.github.io/sonus/\(page)") { openURL(url) }
    }
}

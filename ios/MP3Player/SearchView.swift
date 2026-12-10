import SwiftUI

/// Search: a page pushed from the header, with the field focused and results as you type.
struct SearchView: View {
    @EnvironmentObject private var libraryStore: LibraryStore
    @Environment(\.dismiss) private var dismiss

    @State private var query = ""
    @FocusState private var isFieldFocused: Bool

    private var trimmedQuery: String { query.trimmingCharacters(in: .whitespacesAndNewlines) }

    private var songResults: [Song] { LibrarySearch.rank(trimmedQuery, in: libraryStore.songs) }

    private var playlistResults: [Playlist] {
        let needle = LibrarySearch.normalize(trimmedQuery)
        return libraryStore.playlists.filter { LibrarySearch.normalize($0.name).localizedStandardContains(needle) }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                HStack(spacing: 4) {
                    HeaderIconButton(systemImage: "chevron.left", label: "Back") { dismiss() }
                    searchField
                }

                if !trimmedQuery.isEmpty {
                    results
                }
            }
            .padding(.horizontal, ScreenMetrics.pageMargin)
            .padding(.top, 8)
            .padding(.bottom, 24)
        }
        .dismissesKeyboardOnScroll()
        .background(Theme.backgroundBase)
        .hidesNavigationBar()
        .onAppear { isFieldFocused = true }
    }

    private var searchField: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(Theme.accentInk)
                .accessibilityHidden(true)

            TextField(
                "Search your library",
                text: $query,
                prompt: Text("Songs, artists or playlists").foregroundColor(Theme.accentInk.opacity(0.55))
            )
            .font(.system(.body).weight(.regular))
            .foregroundStyle(Theme.accentInk)
            .tint(Theme.accentInk)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .submitLabel(.search)
            .focused($isFieldFocused)
            .accessibilityLabel("Search your library")

            if !query.isEmpty {
                Button {
                    query = ""
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(Theme.accentInk)
                        .frame(width: 32, height: 32)
                }
                .accessibilityLabel("Clear search")
            }
        }
        .padding(.horizontal, 14)
        .frame(minHeight: 48)
        .background(Theme.textPrimary, in: RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous))
    }

    // MARK: Results

    @ViewBuilder
    private var results: some View {
        if songResults.isEmpty && playlistResults.isEmpty {
            VStack(spacing: 8) {
                Text("Couldn't find “\(trimmedQuery)”")
                    .font(.system(.headline).weight(.bold))
                    .foregroundStyle(Theme.textPrimary)
                Text("Try another song, album or artist.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSubtle)
            }
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.top, 48)
        } else {
            VStack(alignment: .leading, spacing: 4) {
                ForEach(playlistResults) { playlist in
                    LibraryItemRow(collection: .playlist(playlist.id))
                }
                SongList(songs: songResults, context: .search)
            }
        }
    }
}

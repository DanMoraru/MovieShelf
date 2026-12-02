import SwiftUI

/// Discover tab: browse TMDB lists/genres, or search when the search bar has text.
struct DiscoverView: View {
    let repository: MovieRepository
    @State private var viewModel = DiscoverViewModel()

    private let columns = [GridItem(.adaptive(minimum: 105), spacing: 12)]

    var body: some View {
        NavigationStack {
            Group {
                if viewModel.isSearching {
                    searchContent
                } else {
                    browseContent
                }
            }
            .navigationTitle("Discover")
            .navigationDestination(for: MovieSummary.self) { summary in
                MovieDetailView(summary: summary, repository: repository)
            }
            .searchable(text: $viewModel.query, prompt: "Search movies")
            .toolbar { genreMenu }
            .task(id: viewModel.source) { await viewModel.loadBrowse() }
            .task(id: viewModel.trimmedQuery) { await viewModel.runSearch() }
            .task { await viewModel.loadGenres() }
        }
    }

    // MARK: Browse

    private var browseContent: some View {
        let browse = viewModel.browse
        return ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                sourcePicker

                if let error = browse.errorMessage, browse.movies.isEmpty {
                    ErrorStateView(message: error) {
                        Task { await browse.reload() }
                    }
                    .padding(.top, 40)
                } else {
                    LazyVGrid(columns: columns, spacing: 16) {
                        ForEach(browse.movies) { movie in
                            NavigationLink(value: MovieSummary(movie)) {
                                MovieGridCell(movie: movie)
                            }
                            .buttonStyle(.plain)
                            .onAppear {
                                Task { await browse.loadMoreIfNeeded(currentItem: movie) }
                            }
                        }
                    }
                    .padding(.horizontal)
                }

                if browse.isLoading {
                    ProgressView()
                        .frame(maxWidth: .infinity)
                        .padding()
                }
            }
            .padding(.vertical)
        }
        .refreshable { await browse.reload() }
    }

    private var sourcePicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(MovieCategory.allCases) { category in
                    FilterChip(title: category.title, isSelected: viewModel.isSelected(category)) {
                        viewModel.select(category)
                    }
                }
                if let genre = viewModel.selectedGenre {
                    FilterChip(title: genre.name, isSelected: true) {}
                }
            }
            .padding(.horizontal)
        }
    }

    @ToolbarContentBuilder
    private var genreMenu: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Menu {
                ForEach(viewModel.genres) { genre in
                    Button(genre.name) { viewModel.select(genre) }
                }
            } label: {
                Label("Genres", systemImage: "line.3.horizontal.decrease.circle")
            }
            .disabled(viewModel.genres.isEmpty)
        }
    }

    // MARK: Search

    @ViewBuilder
    private var searchContent: some View {
        let search = viewModel.search
        if let error = search.errorMessage, search.movies.isEmpty {
            ErrorStateView(message: error) {
                Task { await search.reload() }
            }
        } else if search.hasLoaded && search.movies.isEmpty && !search.isLoading {
            ContentUnavailableView.search(text: viewModel.trimmedQuery)
        } else {
            List {
                ForEach(search.movies) { movie in
                    NavigationLink(value: MovieSummary(movie)) {
                        MovieRow(movie: movie)
                    }
                    .onAppear {
                        Task { await search.loadMoreIfNeeded(currentItem: movie) }
                    }
                }
                if search.isLoading {
                    ProgressView()
                        .frame(maxWidth: .infinity)
                        .listRowSeparator(.hidden)
                }
            }
            .listStyle(.plain)
        }
    }
}

/// A rounded, tappable filter pill.
struct FilterChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.medium))
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .foregroundStyle(isSelected ? Color.white : Color.primary)
                .background(isSelected ? Color.accentColor : Color(.secondarySystemBackground), in: Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

#if DEBUG
#Preview {
    DiscoverView(repository: PreviewData.repository)
        .modelContainer(PreviewData.container)
}
#endif

import SwiftUI
import SwiftData

/// "My Shelf" tab: the user's Watchlist and Watched lists.
struct LibraryView: View {
    let repository: MovieRepository

    /// Read-only live data; all filtering, sorting and writes happen in the ViewModel.
    @Query(sort: \SavedMovie.dateAdded, order: .reverse) private var allMovies: [SavedMovie]
    @State private var viewModel: LibraryViewModel

    init(repository: MovieRepository) {
        self.repository = repository
        _viewModel = State(initialValue: LibraryViewModel(repository: repository))
    }

    var body: some View {
        let movies = viewModel.visibleMovies(from: allMovies)

        NavigationStack {
            List {
                ForEach(movies) { movie in
                    NavigationLink(value: MovieSummary(movie)) {
                        LibraryRow(movie: movie)
                    }
                    .swipeActions(edge: .trailing) {
                        Button(role: .destructive) {
                            withAnimation { viewModel.delete(movie) }
                        } label: {
                            Label("Remove", systemImage: "trash")
                        }
                    }
                    .swipeActions(edge: .leading) {
                        Button {
                            withAnimation { viewModel.toggleStatus(of: movie) }
                        } label: {
                            if movie.status == .watchlist {
                                Label("Watched", systemImage: "checkmark.circle")
                            } else {
                                Label("Watchlist", systemImage: "bookmark")
                            }
                        }
                        .tint(movie.status == .watchlist ? .green : .blue)
                    }
                }
            }
            .listStyle(.plain)
            .safeAreaInset(edge: .top) {
                Picker("List", selection: $viewModel.selectedList) {
                    ForEach(ListStatus.allCases) { status in
                        Text("\(status.title) (\(viewModel.count(of: status, in: allMovies)))").tag(status)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)
                .padding(.bottom, 8)
                .background(.bar)
            }
            .overlay {
                if movies.isEmpty {
                    emptyState
                }
            }
            .navigationTitle("My Shelf")
            .navigationDestination(for: MovieSummary.self) { summary in
                MovieDetailView(summary: summary, repository: repository)
            }
            .searchable(text: $viewModel.searchText, prompt: "Filter my shelf")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Picker("Sort by", selection: $viewModel.sortOrder) {
                            ForEach(LibrarySort.allCases) { sort in
                                Text(sort.rawValue).tag(sort)
                            }
                        }
                    } label: {
                        Label("Sort", systemImage: "arrow.up.arrow.down")
                    }
                }
            }
            .errorAlert($viewModel.errorMessage)
        }
    }

    @ViewBuilder
    private var emptyState: some View {
        if !viewModel.searchText.isEmpty {
            ContentUnavailableView.search(text: viewModel.searchText)
        } else if viewModel.selectedList == .watchlist {
            ContentUnavailableView(
                "Your watchlist is empty",
                systemImage: "bookmark",
                description: Text("Find a movie in Discover and tap Watchlist to save it here.")
            )
        } else {
            ContentUnavailableView(
                "No watched movies yet",
                systemImage: "checkmark.circle",
                description: Text("Mark movies as watched to rate and review them.")
            )
        }
    }
}

/// One saved movie row, reused by My Shelf and list details.
struct LibraryRow: View {
    let movie: SavedMovie

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            PosterImage(path: movie.posterPath, size: "w185", cornerRadius: 6)
                .frame(width: 55)

            VStack(alignment: .leading, spacing: 4) {
                Text(movie.title)
                    .font(.headline)
                    .lineLimit(2)

                if let year = movie.year {
                    Text(year)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                if movie.status == .watched {
                    if movie.userRating > 0 {
                        StarRatingView(rating: .constant(movie.userRating), starSize: 12, isEditable: false)
                    }
                    if !movie.review.isEmpty {
                        Text(movie.review)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }
                } else {
                    Text("Added \(movie.dateAdded.formatted(.relative(presentation: .named)))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.vertical, 4)
    }
}

#if DEBUG
#Preview {
    LibraryView(repository: PreviewData.repository)
        .modelContainer(PreviewData.container)
}
#endif

import Foundation
import Observation

/// What the browse grid is currently showing.
enum BrowseSource: Hashable {
    case category(MovieCategory)
    case genre(TMDBGenre)

    var title: String {
        switch self {
        case .category(let category): return category.title
        case .genre(let genre): return genre.name
        }
    }
}

/// Discover tab logic: browse lists/genres and debounced search.
@MainActor
@Observable
final class DiscoverViewModel {
    /// Paged results for the browse grid and for search.
    let browse = PagedMovieLoader()
    let search = PagedMovieLoader()

    var query = ""
    var source: BrowseSource = .category(.trending)
    private(set) var genres: [TMDBGenre] = []

    private let service: TMDBService

    init(service: TMDBService = .shared) {
        self.service = service
    }

    var trimmedQuery: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// True when the search bar has text, so the search results replace the grid.
    var isSearching: Bool { !trimmedQuery.isEmpty }

    func isSelected(_ category: MovieCategory) -> Bool {
        source == .category(category)
    }

    /// The genre currently browsed, if any (shown as an extra chip).
    var selectedGenre: TMDBGenre? {
        if case .genre(let genre) = source { return genre }
        return nil
    }

    func select(_ category: MovieCategory) { source = .category(category) }
    func select(_ genre: TMDBGenre) { source = .genre(genre) }

    // MARK: Loading

    func loadBrowse() async {
        let service = self.service
        switch source {
        case .category(let category):
            await browse.load { page in
                try await service.movies(in: category, page: page)
            }
        case .genre(let genre):
            await browse.load { page in
                try await service.discover(genreID: genre.id, page: page)
            }
        }
    }

    /// Call whenever `trimmedQuery` changes. Waits briefly so we don't
    /// send a request on every keystroke (the view cancels stale calls).
    func runSearch() async {
        let text = trimmedQuery
        guard !text.isEmpty else {
            search.clear()
            return
        }
        try? await Task.sleep(for: .milliseconds(350))
        guard !Task.isCancelled else { return }

        let service = self.service
        await search.load { page in
            try await service.searchMovies(query: text, page: page)
        }
    }

    func loadGenres() async {
        guard genres.isEmpty else { return }
        genres = (try? await service.genres()) ?? []
    }
}

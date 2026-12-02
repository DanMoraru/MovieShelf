import Foundation
import Observation

/// Loads TMDB results page by page (infinite scroll).
/// Used for both the browse grid and the search results.
@MainActor
@Observable
final class PagedMovieLoader {
    typealias Fetch = (_ page: Int) async throws -> TMDBPagedResponse<TMDBMovie>

    private(set) var movies: [TMDBMovie] = []
    private(set) var isLoading = false
    private(set) var hasLoaded = false
    private(set) var errorMessage: String?

    private var fetch: Fetch?
    private var currentPage = 0
    private var totalPages = 1
    /// Bumped on every reset so late responses from an old query are ignored.
    private var generation = 0

    var canLoadMore: Bool { currentPage < totalPages }

    /// Starts over with a new source (new search text, category, genre...).
    func load(using fetch: @escaping Fetch) async {
        reset()
        self.fetch = fetch
        await loadNextPage()
    }

    /// Reloads the current source from page 1 (pull to refresh / retry).
    func reload() async {
        guard let fetch else { return }
        await load(using: fetch)
    }

    /// Call from each row's `onAppear`; fetches the next page near the end of the list.
    func loadMoreIfNeeded(currentItem: TMDBMovie) async {
        guard let index = movies.firstIndex(where: { $0.id == currentItem.id }),
              index >= movies.count - 6 else { return }
        await loadNextPage()
    }

    func clear() {
        reset()
        fetch = nil
    }

    private func reset() {
        generation += 1
        movies = []
        currentPage = 0
        totalPages = 1
        hasLoaded = false
        isLoading = false
        errorMessage = nil
    }

    private func loadNextPage() async {
        guard let fetch, !isLoading, canLoadMore else { return }
        let requestGeneration = generation
        isLoading = true
        errorMessage = nil

        do {
            let response = try await fetch(currentPage + 1)
            guard requestGeneration == generation else { return }

            // TMDB occasionally repeats a movie across pages; skip duplicates.
            var seen = Set(movies.map(\.id))
            let newMovies = response.results.filter { seen.insert($0.id).inserted }

            movies.append(contentsOf: newMovies)
            currentPage = response.page
            totalPages = response.totalPages
            hasLoaded = true
        } catch {
            guard requestGeneration == generation, !error.isCancellation else { return }
            errorMessage = error.localizedDescription
        }

        if requestGeneration == generation {
            isLoading = false
        }
    }
}

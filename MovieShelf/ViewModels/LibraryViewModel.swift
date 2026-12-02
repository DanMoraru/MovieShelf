import Foundation
import Observation

enum LibrarySort: String, CaseIterable, Identifiable {
    case recent = "Most Recent"
    case title = "Title"
    case rating = "My Rating"

    var id: String { rawValue }
}

/// "My Shelf" logic: filtering, sorting and shelf actions.
/// The view supplies the movies from `@Query` so the list updates automatically.
@MainActor
@Observable
final class LibraryViewModel: ErrorReporting {
    var selectedList: ListStatus = .watchlist
    var sortOrder: LibrarySort = .recent
    var searchText = ""
    var errorMessage: String?

    private let repository: MovieRepository

    init(repository: MovieRepository) {
        self.repository = repository
    }

    /// Movies for the selected shelf, filtered by the search text and sorted.
    func visibleMovies(from all: [SavedMovie]) -> [SavedMovie] {
        let filtered = all.filter { movie in
            movie.status == selectedList &&
            (searchText.isEmpty || movie.title.localizedCaseInsensitiveContains(searchText))
        }
        switch sortOrder {
        case .recent:
            return filtered.sorted { ($0.dateWatched ?? $0.dateAdded) > ($1.dateWatched ?? $1.dateAdded) }
        case .title:
            return filtered.sorted { $0.title.localizedCompare($1.title) == .orderedAscending }
        case .rating:
            return filtered.sorted { $0.userRating > $1.userRating }
        }
    }

    func count(of status: ListStatus, in all: [SavedMovie]) -> Int {
        all.filter { $0.status == status }.count
    }

    func delete(_ movie: SavedMovie) {
        attempt { try repository.delete(movie) }
    }

    /// Watchlist <-> Watched.
    func toggleStatus(of movie: SavedMovie) {
        attempt {
            try repository.setStatus(movie.status == .watchlist ? .watched : .watchlist, for: movie)
        }
    }
}

import Foundation
import SwiftData

/// Data layer: every SwiftData write (and lookup) goes through here.
/// ViewModels call these methods; Views never touch the ModelContext directly.
/// (Views may still use `@Query` to *read* and auto-refresh lists.)
@MainActor
final class MovieRepository {
    private let context: ModelContext

    init(context: ModelContext) {
        self.context = context
    }

    // MARK: - Saved movies (CRUD)

    /// Read: the saved copy of a TMDB movie, if the user has saved it.
    func savedMovie(tmdbID: Int) -> SavedMovie? {
        var descriptor = FetchDescriptor<SavedMovie>(
            predicate: #Predicate { $0.tmdbID == tmdbID }
        )
        descriptor.fetchLimit = 1
        return try? context.fetch(descriptor).first
    }

    /// Create (or update if it already exists) a saved movie with the given status.
    @discardableResult
    func saveMovie(_ summary: MovieSummary, detail: TMDBMovieDetail?, status: ListStatus) throws -> SavedMovie {
        if let existing = savedMovie(tmdbID: summary.id) {
            try setStatus(status, for: existing)
            return existing
        }
        let movie = SavedMovie(summary: summary, detail: detail, status: status)
        context.insert(movie)
        try persist()
        return movie
    }

    /// Update: move a movie between Watchlist and Watched.
    func setStatus(_ status: ListStatus, for movie: SavedMovie) throws {
        switch status {
        case .watched: movie.markWatched()
        case .watchlist: movie.moveToWatchlist()
        }
        try persist()
    }

    /// Update: the user's rating, review and watch date. Rating implies watched.
    func saveReview(for movie: SavedMovie, rating: Int, review: String, watchedOn date: Date) throws {
        movie.userRating = min(max(rating, 0), 5)
        movie.review = review.trimmingCharacters(in: .whitespacesAndNewlines)
        movie.status = .watched
        movie.dateWatched = date
        try persist()
    }

    /// Update: refresh cached TMDB info (genres/runtime feed the Stats tab).
    func refresh(_ movie: SavedMovie, with detail: TMDBMovieDetail) {
        movie.update(from: detail)
        try? persist()
    }

    /// Delete: removes the movie from the shelf and from every list.
    func delete(_ movie: SavedMovie) throws {
        context.delete(movie)
        try persist()
    }

    // MARK: - Custom lists (CRUD)

    /// Create a new list.
    @discardableResult
    func createList(name: String, emoji: String, notes: String) throws -> MovieList {
        let list = MovieList(
            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
            emoji: emoji,
            notes: notes.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        context.insert(list)
        try persist()
        return list
    }

    /// Update a list's name, icon or description.
    func updateList(_ list: MovieList, name: String, emoji: String, notes: String) throws {
        list.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        list.emoji = emoji
        list.notes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        try persist()
    }

    /// Delete a list. Its movies stay on the shelf.
    func delete(_ list: MovieList) throws {
        context.delete(list)
        try persist()
    }

    /// Add a saved movie to a list (no duplicates).
    func add(_ movie: SavedMovie, to list: MovieList) throws {
        guard !list.contains(tmdbID: movie.tmdbID) else { return }
        list.movies.append(movie)
        try persist()
    }

    /// Remove a movie from one list (the movie itself is kept).
    func remove(_ movie: SavedMovie, from list: MovieList) throws {
        list.movies.removeAll { $0.tmdbID == movie.tmdbID }
        try persist()
    }

    // MARK: - Saving

    private func persist() throws {
        if context.hasChanges {
            try context.save()
        }
    }
}

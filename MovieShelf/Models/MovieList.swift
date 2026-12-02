import Foundation
import SwiftData

/// A custom list the user creates (e.g. "Date Night", "Horror Month").
///
/// Relationship: many-to-many with `SavedMovie`.
/// - A list holds many movies.
/// - A movie can be in many lists.
/// Deleting a list does NOT delete its movies (`.nullify`), they stay on the shelf.
@Model
final class MovieList {
    var name: String
    var emoji: String
    var notes: String
    var dateCreated: Date

    @Relationship(deleteRule: .nullify, inverse: \SavedMovie.lists)
    var movies: [SavedMovie] = []

    init(name: String, emoji: String = "🎬", notes: String = "", dateCreated: Date = .now) {
        self.name = name
        self.emoji = emoji
        self.notes = notes
        self.dateCreated = dateCreated
    }

    /// Movies sorted by title, since SwiftData to-many relationships are unordered.
    var sortedMovies: [SavedMovie] {
        movies.sorted { $0.title.localizedCompare($1.title) == .orderedAscending }
    }

    func contains(tmdbID: Int) -> Bool {
        movies.contains { $0.tmdbID == tmdbID }
    }
}

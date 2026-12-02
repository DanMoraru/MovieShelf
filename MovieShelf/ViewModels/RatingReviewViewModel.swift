import Foundation
import Observation

/// Holds the draft rating/review while the sheet is open, then saves it.
@MainActor
@Observable
final class RatingReviewViewModel: ErrorReporting {
    let movie: SavedMovie

    var rating: Int
    var review: String
    var watchedDate: Date
    var errorMessage: String?

    private let repository: MovieRepository

    init(movie: SavedMovie, repository: MovieRepository) {
        self.movie = movie
        self.repository = repository
        self.rating = movie.userRating
        self.review = movie.review
        self.watchedDate = movie.dateWatched ?? .now
    }

    var title: String { movie.title }

    /// Returns true when saved, so the sheet can close.
    func save() -> Bool {
        attempt {
            try repository.saveReview(for: movie, rating: rating, review: review, watchedOn: watchedDate)
        }
    }
}

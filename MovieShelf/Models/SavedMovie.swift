import Foundation
import SwiftData

/// Which shelf a saved movie lives on.
enum ListStatus: String, CaseIterable, Identifiable, Codable {
    case watchlist
    case watched

    var id: String { rawValue }

    var title: String {
        switch self {
        case .watchlist: return "Watchlist"
        case .watched: return "Watched"
        }
    }

    var systemImage: String {
        switch self {
        case .watchlist: return "bookmark"
        case .watched: return "checkmark.circle"
        }
    }
}

/// A movie the user has saved, persisted with SwiftData.
/// We copy the fields we need from TMDB so the shelf and stats work offline.
/// Related to `MovieList` (many-to-many) through `lists`.
@Model
final class SavedMovie {
    @Attribute(.unique) var tmdbID: Int
    var title: String
    var overview: String
    var posterPath: String?
    var backdropPath: String?
    var releaseDate: String?
    var tmdbRating: Double
    var genreNames: [String]
    var runtime: Int?

    /// Stored as a raw string so it's easy to filter/migrate.
    var statusRaw: String
    /// 0 = not rated, otherwise 1...5 stars.
    var userRating: Int
    var review: String
    var dateAdded: Date
    var dateWatched: Date?

    /// Custom lists this movie belongs to (inverse of `MovieList.movies`).
    var lists: [MovieList] = []

    init(
        tmdbID: Int,
        title: String,
        overview: String = "",
        posterPath: String? = nil,
        backdropPath: String? = nil,
        releaseDate: String? = nil,
        tmdbRating: Double = 0,
        genreNames: [String] = [],
        runtime: Int? = nil,
        status: ListStatus = .watchlist,
        userRating: Int = 0,
        review: String = "",
        dateAdded: Date = .now,
        dateWatched: Date? = nil
    ) {
        self.tmdbID = tmdbID
        self.title = title
        self.overview = overview
        self.posterPath = posterPath
        self.backdropPath = backdropPath
        self.releaseDate = releaseDate
        self.tmdbRating = tmdbRating
        self.genreNames = genreNames
        self.runtime = runtime
        self.statusRaw = status.rawValue
        self.userRating = userRating
        self.review = review
        self.dateAdded = dateAdded
        self.dateWatched = dateWatched
    }

    /// Creates a saved movie from what the detail screen knows about it.
    convenience init(summary: MovieSummary, detail: TMDBMovieDetail?, status: ListStatus) {
        self.init(
            tmdbID: summary.id,
            title: summary.title,
            overview: summary.overview,
            posterPath: summary.posterPath,
            backdropPath: summary.backdropPath,
            releaseDate: summary.releaseDate,
            tmdbRating: summary.voteAverage,
            status: status,
            dateWatched: status == .watched ? .now : nil
        )
        if let detail { update(from: detail) }
    }

    var status: ListStatus {
        get { ListStatus(rawValue: statusRaw) ?? .watchlist }
        set { statusRaw = newValue.rawValue }
    }

    var year: String? { MovieFormat.year(from: releaseDate) }

    func markWatched(on date: Date = .now) {
        status = .watched
        if dateWatched == nil { dateWatched = date }
    }

    func moveToWatchlist() {
        status = .watchlist
        dateWatched = nil
    }

    /// Refreshes cached TMDB data (genres + runtime power the Stats tab).
    func update(from detail: TMDBMovieDetail) {
        title = detail.title
        if let overview = detail.overview, !overview.isEmpty { self.overview = overview }
        posterPath = detail.posterPath ?? posterPath
        backdropPath = detail.backdropPath ?? backdropPath
        releaseDate = detail.releaseDate ?? releaseDate
        if let vote = detail.voteAverage { tmdbRating = vote }
        if let genres = detail.genres, !genres.isEmpty { genreNames = genres.map(\.name) }
        if let runtime = detail.runtime, runtime > 0 { self.runtime = runtime }
    }
}

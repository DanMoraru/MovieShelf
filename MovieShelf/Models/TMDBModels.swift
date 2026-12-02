import Foundation

// MARK: - API response types
// Decoded with `.convertFromSnakeCase`, so `poster_path` -> `posterPath`, etc.
// Most fields are optional because TMDB omits or nulls them for obscure titles.

struct TMDBPagedResponse<T: Decodable>: Decodable {
    let page: Int
    let results: [T]
    let totalPages: Int
    let totalResults: Int
}

/// A movie as it appears in search / list results.
struct TMDBMovie: Decodable, Identifiable, Hashable {
    let id: Int
    let title: String
    let overview: String?
    let posterPath: String?
    let backdropPath: String?
    let releaseDate: String?
    let voteAverage: Double?
    let voteCount: Int?
    let genreIds: [Int]?
}

/// Full movie details from `/movie/{id}?append_to_response=credits`.
struct TMDBMovieDetail: Decodable, Identifiable {
    let id: Int
    let title: String
    let overview: String?
    let tagline: String?
    let posterPath: String?
    let backdropPath: String?
    let releaseDate: String?
    let voteAverage: Double?
    let voteCount: Int?
    let runtime: Int?
    let genres: [TMDBGenre]?
    let credits: TMDBCredits?
}

struct TMDBGenre: Decodable, Identifiable, Hashable {
    let id: Int
    let name: String
}

struct TMDBGenreList: Decodable {
    let genres: [TMDBGenre]
}

struct TMDBCredits: Decodable {
    let cast: [TMDBCastMember]
}

struct TMDBCastMember: Decodable, Identifiable {
    let creditId: String
    let name: String
    let character: String?
    let profilePath: String?

    // The same actor can appear twice with different roles, so use the credit id.
    var id: String { creditId }
}

// MARK: - App-side summary used for navigation

/// Lightweight value passed between screens. Built from either an API result
/// or a saved movie, so the detail screen works for both.
struct MovieSummary: Hashable, Identifiable {
    let id: Int
    let title: String
    let overview: String
    let posterPath: String?
    let backdropPath: String?
    let releaseDate: String?
    let voteAverage: Double

    var year: String? { MovieFormat.year(from: releaseDate) }
}

extension MovieSummary {
    init(_ movie: TMDBMovie) {
        self.init(
            id: movie.id,
            title: movie.title,
            overview: movie.overview ?? "",
            posterPath: movie.posterPath,
            backdropPath: movie.backdropPath,
            releaseDate: movie.releaseDate,
            voteAverage: movie.voteAverage ?? 0
        )
    }

    init(_ saved: SavedMovie) {
        self.init(
            id: saved.tmdbID,
            title: saved.title,
            overview: saved.overview,
            posterPath: saved.posterPath,
            backdropPath: saved.backdropPath,
            releaseDate: saved.releaseDate,
            voteAverage: saved.tmdbRating
        )
    }
}

// MARK: - Formatting helpers

enum MovieFormat {
    /// "2010-07-15" -> "2010". Returns nil for missing/empty dates.
    static func year(from releaseDate: String?) -> String? {
        guard let releaseDate, releaseDate.count >= 4 else { return nil }
        return String(releaseDate.prefix(4))
    }

    /// 148 -> "2h 28m"
    static func runtime(_ minutes: Int?) -> String? {
        guard let minutes, minutes > 0 else { return nil }
        let hours = minutes / 60
        let mins = minutes % 60
        if hours == 0 { return "\(mins)m" }
        return mins == 0 ? "\(hours)h" : "\(hours)h \(mins)m"
    }

    static func rating(_ value: Double) -> String {
        String(format: "%.1f", value)
    }
}

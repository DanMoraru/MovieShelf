import Foundation
import Observation

/// Detail screen logic: loads full TMDB info and handles shelf actions.
@MainActor
@Observable
final class MovieDetailViewModel: ErrorReporting {
    let summary: MovieSummary

    private(set) var detail: TMDBMovieDetail?
    private(set) var loadError: String?
    /// The saved copy of this movie, if it's on the user's shelf.
    private(set) var saved: SavedMovie?

    /// Set to present the Rate & Review sheet.
    var reviewTarget: SavedMovie?
    var isShowingListPicker = false
    var errorMessage: String?

    private let repository: MovieRepository
    private let service: TMDBService

    init(summary: MovieSummary, repository: MovieRepository, service: TMDBService = .shared) {
        self.summary = summary
        self.repository = repository
        self.service = service
        self.saved = repository.savedMovie(tmdbID: summary.id)
    }

    // MARK: Display values (prefer fresh API detail, fall back to the summary)

    var title: String { detail?.title ?? summary.title }

    var overview: String {
        let text = detail?.overview ?? summary.overview
        return text.isEmpty ? "No synopsis available." : text
    }

    var tagline: String? {
        guard let tagline = detail?.tagline, !tagline.isEmpty else { return nil }
        return tagline
    }

    var posterPath: String? { detail?.posterPath ?? summary.posterPath }
    var backdropPath: String? { detail?.backdropPath ?? summary.backdropPath }
    var voteAverage: Double { detail?.voteAverage ?? summary.voteAverage }
    var genreNames: [String] { detail?.genres?.map(\.name) ?? saved?.genreNames ?? [] }
    var cast: [TMDBCastMember] { Array((detail?.credits?.cast ?? []).prefix(15)) }

    var metaLine: String {
        [
            MovieFormat.year(from: detail?.releaseDate ?? summary.releaseDate),
            MovieFormat.runtime(detail?.runtime ?? saved?.runtime),
        ]
        .compactMap { $0 }
        .joined(separator: " · ")
    }

    var isOnWatchlist: Bool { saved?.status == .watchlist }
    var isWatched: Bool { saved?.status == .watched }

    var hasReview: Bool {
        guard let saved else { return false }
        return saved.userRating > 0 || !saved.review.isEmpty
    }

    /// e.g. "In 🧠 Mind-Benders, 🍿 Weekend Picks"
    var listsText: String? {
        guard let lists = saved?.lists, !lists.isEmpty else { return nil }
        let names = lists
            .sorted { $0.name.localizedCompare($1.name) == .orderedAscending }
            .map { "\($0.emoji) \($0.name)" }
        return "In " + names.joined(separator: ", ")
    }

    // MARK: Loading

    func loadDetail() async {
        guard detail == nil else { return }
        do {
            let fetched = try await service.movieDetail(id: summary.id)
            detail = fetched
            loadError = nil
            // Keep the saved copy's genres/runtime fresh for the Stats tab.
            if let saved {
                repository.refresh(saved, with: fetched)
            }
        } catch {
            guard !error.isCancellation else { return }
            loadError = saved == nil
                ? error.localizedDescription
                : "Showing saved info. \(error.localizedDescription)"
        }
    }

    /// Re-reads the saved copy (it may have changed in another tab or sheet).
    func refreshSavedState() {
        saved = repository.savedMovie(tmdbID: summary.id)
    }

    // MARK: Shelf actions

    func toggleWatchlist() {
        attempt {
            if let current = saved {
                if current.status == .watchlist {
                    try repository.delete(current)
                    saved = nil
                } else {
                    try repository.setStatus(.watchlist, for: current)
                }
            } else {
                saved = try repository.saveMovie(summary, detail: detail, status: .watchlist)
            }
        }
    }

    func toggleWatched() {
        attempt {
            if let current = saved {
                try repository.setStatus(current.status == .watched ? .watchlist : .watched, for: current)
            } else {
                saved = try repository.saveMovie(summary, detail: detail, status: .watched)
            }
        }
    }

    /// Rating a movie implies you've seen it, so it's marked watched first.
    func openReview() {
        attempt {
            let movie = try repository.saveMovie(summary, detail: detail, status: .watched)
            saved = movie
            reviewTarget = movie
        }
    }

    func openListPicker() {
        isShowingListPicker = true
    }

    func removeFromShelf() {
        guard let current = saved else { return }
        attempt {
            try repository.delete(current)
            saved = nil
        }
    }
}

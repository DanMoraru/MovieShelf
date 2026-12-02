#if DEBUG
import Foundation
import SwiftData

/// In-memory SwiftData store with sample data, used only by SwiftUI previews.
@MainActor
enum PreviewData {
    static let container: ModelContainer = {
        let container = DataController.makeContainer(inMemory: true)
        let context = container.mainContext

        let movies = SavedMovie.samples
        movies.forEach { context.insert($0) }

        let mindBenders = MovieList(name: "Mind-Benders", emoji: "🧠", notes: "Movies that need a second watch.")
        context.insert(mindBenders)
        mindBenders.movies = [movies[0], movies[1]]

        let weekend = MovieList(name: "Weekend Picks", emoji: "🍿")
        context.insert(weekend)
        weekend.movies = [movies[3], movies[4]]

        try? context.save()
        return container
    }()

    static let repository = MovieRepository(context: container.mainContext)

    /// The first sample list, fetched from the preview store.
    static var sampleList: MovieList {
        let lists = (try? container.mainContext.fetch(FetchDescriptor<MovieList>(sortBy: [SortDescriptor(\.name)]))) ?? []
        return lists.first ?? MovieList(name: "Sample List")
    }

    /// A movie summary for previewing the detail screen.
    static let summary = MovieSummary(
        id: 27205,
        title: "Inception",
        overview: "A thief who steals corporate secrets through dream-sharing technology is given the task of planting an idea.",
        posterPath: nil,
        backdropPath: nil,
        releaseDate: "2010-07-15",
        voteAverage: 8.4
    )
}

extension SavedMovie {
    /// Fresh sample movies. Only create these after `PreviewData.container` exists.
    static var samples: [SavedMovie] {
        let calendar = Calendar.current
        func daysAgo(_ days: Int) -> Date { calendar.date(byAdding: .day, value: -days, to: .now) ?? .now }

        return [
            SavedMovie(tmdbID: 27205, title: "Inception",
                       overview: "A thief who steals corporate secrets through dream-sharing technology is given the task of planting an idea.",
                       releaseDate: "2010-07-15", tmdbRating: 8.4,
                       genreNames: ["Action", "Science Fiction", "Adventure"], runtime: 148,
                       status: .watched, userRating: 5, review: "Still holds up. That ending!",
                       dateAdded: daysAgo(90), dateWatched: daysAgo(80)),
            SavedMovie(tmdbID: 157336, title: "Interstellar",
                       overview: "A team of explorers travel through a wormhole in space.",
                       releaseDate: "2014-11-05", tmdbRating: 8.4,
                       genreNames: ["Adventure", "Drama", "Science Fiction"], runtime: 169,
                       status: .watched, userRating: 4,
                       dateAdded: daysAgo(60), dateWatched: daysAgo(45)),
            SavedMovie(tmdbID: 496243, title: "Parasite",
                       overview: "A poor family schemes to become employed by a wealthy family.",
                       releaseDate: "2019-05-30", tmdbRating: 8.5,
                       genreNames: ["Comedy", "Thriller", "Drama"], runtime: 133,
                       status: .watched, userRating: 5, review: "Brilliant.",
                       dateAdded: daysAgo(20), dateWatched: daysAgo(10)),
            SavedMovie(tmdbID: 155, title: "The Dark Knight",
                       releaseDate: "2008-07-16", tmdbRating: 8.5,
                       genreNames: ["Drama", "Action", "Crime", "Thriller"], runtime: 152,
                       status: .watchlist, dateAdded: daysAgo(3)),
            SavedMovie(tmdbID: 438631, title: "Dune",
                       releaseDate: "2021-09-15", tmdbRating: 7.8,
                       genreNames: ["Science Fiction", "Adventure"], runtime: 155,
                       status: .watchlist, dateAdded: daysAgo(1)),
        ]
    }
}
#endif

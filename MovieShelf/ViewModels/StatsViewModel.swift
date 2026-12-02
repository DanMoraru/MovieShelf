import Foundation

/// Turns saved movies into the numbers the Stats charts display.
/// It's a value type built from the current `@Query` results each time
/// the view refreshes, so the charts always match the data.
struct StatsViewModel {
    struct MonthCount: Identifiable {
        let month: Date
        let count: Int
        var id: Date { month }
    }

    struct RatingCount: Identifiable {
        let stars: Int
        let count: Int
        var id: Int { stars }
        var label: String { "\(stars)★" }
    }

    struct GenreCount: Identifiable {
        let name: String
        let count: Int
        var id: String { name }
    }

    let watched: [SavedMovie]
    let watchlistCount: Int
    let listCount: Int
    let monthlyCounts: [MonthCount]
    let ratingCounts: [RatingCount]
    let genreCounts: [GenreCount]

    init(movies: [SavedMovie], listCount: Int = 0, calendar: Calendar = .current, now: Date = .now) {
        let watched = movies.filter { $0.status == .watched }
        self.watched = watched
        self.watchlistCount = movies.count - watched.count
        self.listCount = listCount
        self.monthlyCounts = Self.monthlyCounts(for: watched, calendar: calendar, now: now)
        self.ratingCounts = (1...5).map { stars in
            RatingCount(stars: stars, count: watched.filter { $0.userRating == stars }.count)
        }
        self.genreCounts = Self.genreCounts(for: watched)
    }

    var hasData: Bool { !watched.isEmpty }

    /// Average of rated movies only (nil if nothing is rated).
    var averageRating: Double? {
        let rated = watched.filter { $0.userRating > 0 }
        guard !rated.isEmpty else { return nil }
        return Double(rated.map(\.userRating).reduce(0, +)) / Double(rated.count)
    }

    var averageRatingText: String {
        averageRating.map { String(format: "%.1f ★", $0) } ?? "—"
    }

    var hoursWatchedText: String {
        let hours = Double(watched.compactMap(\.runtime).reduce(0, +)) / 60
        return String(format: "%.0f", hours)
    }

    // MARK: Calculations

    /// Movies watched in each of the last 6 months (including this one).
    private static func monthlyCounts(for watched: [SavedMovie], calendar: Calendar, now: Date) -> [MonthCount] {
        guard let startOfThisMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: now)) else {
            return []
        }
        return (0..<6).reversed().compactMap { offset in
            guard let month = calendar.date(byAdding: .month, value: -offset, to: startOfThisMonth) else { return nil }
            let count = watched.filter { movie in
                guard let date = movie.dateWatched else { return false }
                return calendar.isDate(date, equalTo: month, toGranularity: .month)
            }.count
            return MonthCount(month: month, count: count)
        }
    }

    /// Top 5 genres among watched movies; everything else grouped as "Other".
    private static func genreCounts(for watched: [SavedMovie]) -> [GenreCount] {
        var counts: [String: Int] = [:]
        for movie in watched {
            for genre in movie.genreNames {
                counts[genre, default: 0] += 1
            }
        }
        let sorted = counts.sorted { $0.value == $1.value ? $0.key < $1.key : $0.value > $1.value }
        var result = sorted.prefix(5).map { GenreCount(name: $0.key, count: $0.value) }
        let other = sorted.dropFirst(5).reduce(0) { $0 + $1.value }
        if other > 0 {
            result.append(GenreCount(name: "Other", count: other))
        }
        return result
    }
}

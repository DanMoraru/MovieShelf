import SwiftUI

/// Poster + title, used in the browse grid.
struct MovieGridCell: View {
    let movie: TMDBMovie

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            PosterImage(path: movie.posterPath, size: "w342")

            Text(movie.title)
                .font(.caption.weight(.semibold))
                .lineLimit(2, reservesSpace: true)
                .multilineTextAlignment(.leading)

            HStack(spacing: 4) {
                if let year = MovieFormat.year(from: movie.releaseDate) {
                    Text(year)
                }
                if let vote = movie.voteAverage, vote > 0 {
                    Image(systemName: "star.fill")
                        .foregroundStyle(.orange)
                    Text(MovieFormat.rating(vote))
                }
            }
            .font(.caption2)
            .foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
    }
}

/// Horizontal row with a small poster, used for search results.
struct MovieRow: View {
    let movie: TMDBMovie

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            PosterImage(path: movie.posterPath, size: "w185", cornerRadius: 6)
                .frame(width: 60)

            VStack(alignment: .leading, spacing: 4) {
                Text(movie.title)
                    .font(.headline)
                    .lineLimit(2)

                HStack(spacing: 6) {
                    if let year = MovieFormat.year(from: movie.releaseDate) {
                        Text(year)
                    }
                    if let vote = movie.voteAverage, vote > 0 {
                        Label(MovieFormat.rating(vote), systemImage: "star.fill")
                            .labelStyle(.titleAndIcon)
                    }
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)

                if let overview = movie.overview, !overview.isEmpty {
                    Text(overview)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(3)
                }
            }
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }
}

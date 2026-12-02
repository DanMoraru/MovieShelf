import SwiftUI

/// Poster, synopsis, TMDB rating, cast, plus shelf/list actions and the user's own review.
struct MovieDetailView: View {
    private let repository: MovieRepository
    @State private var viewModel: MovieDetailViewModel

    init(summary: MovieSummary, repository: MovieRepository) {
        self.repository = repository
        _viewModel = State(initialValue: MovieDetailViewModel(summary: summary, repository: repository))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                if viewModel.backdropPath != nil {
                    BackdropImage(path: viewModel.backdropPath)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }

                header
                shelfActions

                if viewModel.isWatched, let saved = viewModel.saved {
                    MyReviewCard(movie: saved)
                }

                DetailSection(title: "Synopsis") {
                    Text(viewModel.overview)
                }

                if !viewModel.cast.isEmpty {
                    DetailSection(title: "Cast") {
                        CastStrip(cast: viewModel.cast)
                    }
                }

                if let loadError = viewModel.loadError {
                    Label(loadError, systemImage: "wifi.exclamationmark")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Text("Movie data and images provided by TMDB. This product uses the TMDB API but is not endorsed or certified by TMDB.")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
            .padding()
        }
        .navigationTitle(viewModel.title)
        .navigationBarTitleDisplayMode(.inline)
        .task { await viewModel.loadDetail() }
        .onAppear { viewModel.refreshSavedState() }
        .sheet(item: $viewModel.reviewTarget, onDismiss: { viewModel.refreshSavedState() }) { movie in
            RatingReviewSheet(movie: movie, repository: repository)
        }
        .sheet(isPresented: $viewModel.isShowingListPicker, onDismiss: { viewModel.refreshSavedState() }) {
            AddToListSheet(summary: viewModel.summary, detail: viewModel.detail, repository: repository)
        }
        .errorAlert($viewModel.errorMessage)
    }

    // MARK: Header

    private var header: some View {
        HStack(alignment: .top, spacing: 16) {
            PosterImage(path: viewModel.posterPath, size: "w500")
                .frame(width: 120)
                .shadow(radius: 4, y: 2)

            VStack(alignment: .leading, spacing: 6) {
                Text(viewModel.title)
                    .font(.title2.bold())

                if let tagline = viewModel.tagline {
                    Text(tagline)
                        .font(.subheadline)
                        .italic()
                        .foregroundStyle(.secondary)
                }

                if !viewModel.metaLine.isEmpty {
                    Text(viewModel.metaLine)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                if !viewModel.genreNames.isEmpty {
                    Text(viewModel.genreNames.joined(separator: ", "))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                if viewModel.voteAverage > 0 {
                    HStack(spacing: 4) {
                        Image(systemName: "star.fill")
                            .foregroundStyle(.orange)
                        Text(MovieFormat.rating(viewModel.voteAverage))
                            .bold()
                        Text("/ 10 on TMDB")
                            .foregroundStyle(.secondary)
                    }
                    .font(.subheadline)
                    .padding(.top, 4)
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }

    // MARK: Actions

    private var shelfActions: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                Button { viewModel.toggleWatchlist() } label: {
                    Label(viewModel.isOnWatchlist ? "On Watchlist" : "Watchlist",
                          systemImage: viewModel.isOnWatchlist ? "bookmark.fill" : "bookmark")
                        .frame(maxWidth: .infinity)
                }

                Button { viewModel.toggleWatched() } label: {
                    Label(viewModel.isWatched ? "Watched" : "Mark Watched",
                          systemImage: viewModel.isWatched ? "checkmark.circle.fill" : "checkmark.circle")
                        .frame(maxWidth: .infinity)
                }
            }
            .buttonStyle(.bordered)

            Button { viewModel.openReview() } label: {
                Label(viewModel.hasReview ? "Edit Rating & Review" : "Rate & Review", systemImage: "star.bubble")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)

            Button { viewModel.openListPicker() } label: {
                Label("Add to List", systemImage: "text.badge.plus")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)

            if let listsText = viewModel.listsText {
                Text(listsText)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            if viewModel.saved != nil {
                Button("Remove from My Shelf", role: .destructive) { viewModel.removeFromShelf() }
                    .font(.footnote)
            }
        }
        .controlSize(.large)
    }
}

// MARK: - Small reusable pieces

/// A titled block of content on the detail screen.
struct DetailSection<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.headline)
            content
        }
    }
}

/// The user's own stars, review and watch date.
private struct MyReviewCard: View {
    let movie: SavedMovie

    var body: some View {
        DetailSection(title: "My Rating") {
            VStack(alignment: .leading, spacing: 8) {
                if movie.userRating > 0 {
                    StarRatingView(rating: .constant(movie.userRating), starSize: 20, isEditable: false)
                } else {
                    Text("Not rated yet")
                        .foregroundStyle(.secondary)
                }
                if !movie.review.isEmpty {
                    Text(movie.review)
                        .font(.callout)
                }
                if let date = movie.dateWatched {
                    Text("Watched \(date.formatted(date: .abbreviated, time: .omitted))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))
        }
    }
}

/// Horizontally scrolling cast photos and names.
private struct CastStrip: View {
    let cast: [TMDBCastMember]

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(alignment: .top, spacing: 14) {
                ForEach(cast) { member in
                    VStack(spacing: 6) {
                        AsyncImage(url: TMDBService.imageURL(path: member.profilePath, size: "w185")) { image in
                            image.resizable().aspectRatio(contentMode: .fill)
                        } placeholder: {
                            Image(systemName: "person.fill")
                                .font(.title2)
                                .foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                                .background(Color(.secondarySystemBackground))
                        }
                        .frame(width: 70, height: 70)
                        .clipShape(Circle())

                        Text(member.name)
                            .font(.caption.weight(.semibold))
                            .lineLimit(2)
                        if let character = member.character, !character.isEmpty {
                            Text(character)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                                .lineLimit(2)
                        }
                    }
                    .frame(width: 84)
                    .multilineTextAlignment(.center)
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }
}

#if DEBUG
#Preview {
    NavigationStack {
        MovieDetailView(summary: PreviewData.summary, repository: PreviewData.repository)
    }
    .modelContainer(PreviewData.container)
}
#endif

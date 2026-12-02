import SwiftUI

/// A TMDB poster at a fixed 2:3 ratio with a placeholder while loading / when missing.
struct PosterImage: View {
    let path: String?
    var size: String = "w342"
    var cornerRadius: CGFloat = 8

    var body: some View {
        Color(.secondarySystemBackground)
            .aspectRatio(2.0 / 3.0, contentMode: .fit)
            .overlay {
                AsyncImage(url: TMDBService.imageURL(path: path, size: size)) { phase in
                    switch phase {
                    case .success(let image):
                        image
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                    case .empty where path != nil:
                        ProgressView()
                    default:
                        placeholder
                    }
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
            .accessibilityHidden(true)
    }

    private var placeholder: some View {
        Image(systemName: "film")
            .font(.title)
            .foregroundStyle(.secondary)
    }
}

/// A wide backdrop image (16:9).
struct BackdropImage: View {
    let path: String?

    var body: some View {
        Color(.secondarySystemBackground)
            .aspectRatio(16.0 / 9.0, contentMode: .fit)
            .overlay {
                AsyncImage(url: TMDBService.imageURL(path: path, size: "w780")) { image in
                    image
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                } placeholder: {
                    Color.clear
                }
            }
            .clipped()
            .accessibilityHidden(true)
    }
}

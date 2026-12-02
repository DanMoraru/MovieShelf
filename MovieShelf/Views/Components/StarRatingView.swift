import SwiftUI

/// 1–5 star rating. Tap a star to set it; tap the same star again to clear.
/// Pass `.constant(value)` with `isEditable: false` for a read-only display.
struct StarRatingView: View {
    @Binding var rating: Int
    var maxRating = 5
    var starSize: CGFloat = 28
    var isEditable = true

    var body: some View {
        HStack(spacing: starSize * 0.2) {
            ForEach(1...maxRating, id: \.self) { star in
                Image(systemName: star <= rating ? "star.fill" : "star")
                    .font(.system(size: starSize))
                    .foregroundStyle(star <= rating ? Color.yellow : Color.secondary)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        guard isEditable else { return }
                        rating = (rating == star) ? 0 : star
                    }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Rating")
        .accessibilityValue(rating == 0 ? "Not rated" : "\(rating) of \(maxRating) stars")
        .accessibilityAdjustableAction { direction in
            guard isEditable else { return }
            switch direction {
            case .increment: rating = min(rating + 1, maxRating)
            case .decrement: rating = max(rating - 1, 0)
            @unknown default: break
            }
        }
    }
}

#Preview {
    VStack(spacing: 20) {
        StarRatingView(rating: .constant(3))
        StarRatingView(rating: .constant(5), starSize: 14, isEditable: false)
    }
}

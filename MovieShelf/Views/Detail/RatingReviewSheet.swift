import SwiftUI

/// Sheet for setting a 1–5 star rating, the watch date, and a written review.
struct RatingReviewSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: RatingReviewViewModel

    init(movie: SavedMovie, repository: MovieRepository) {
        _viewModel = State(initialValue: RatingReviewViewModel(movie: movie, repository: repository))
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Your Rating") {
                    StarRatingView(rating: $viewModel.rating, starSize: 34)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                }

                Section("Watched On") {
                    DatePicker("Date", selection: $viewModel.watchedDate, in: ...Date.now, displayedComponents: .date)
                }

                Section {
                    TextEditor(text: $viewModel.review)
                        .frame(minHeight: 160)
                } header: {
                    Text("Review")
                } footer: {
                    Text("Only you can see this.")
                }
            }
            .navigationTitle(viewModel.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        if viewModel.save() { dismiss() }
                    }
                    .bold()
                }
            }
            .errorAlert($viewModel.errorMessage)
        }
        .presentationDetents([.medium, .large])
    }
}

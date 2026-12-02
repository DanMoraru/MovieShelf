import SwiftUI

/// One custom list: its description and movies. Swipe to remove a movie from the list.
struct ListDetailView: View {
    private let repository: MovieRepository
    @State private var viewModel: ListDetailViewModel

    init(list: MovieList, repository: MovieRepository) {
        self.repository = repository
        _viewModel = State(initialValue: ListDetailViewModel(list: list, repository: repository))
    }

    var body: some View {
        let list = viewModel.list

        List {
            Section {
                VStack(alignment: .leading, spacing: 6) {
                    Text(list.emoji)
                        .font(.system(size: 44))
                    if !list.notes.isEmpty {
                        Text(list.notes)
                            .font(.body)
                    }
                    Text(viewModel.summaryText)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 4)
            }

            Section("Movies") {
                ForEach(viewModel.movies) { movie in
                    NavigationLink(value: MovieSummary(movie)) {
                        LibraryRow(movie: movie)
                    }
                    .swipeActions(edge: .trailing) {
                        Button(role: .destructive) {
                            withAnimation { viewModel.remove(movie) }
                        } label: {
                            Label("Remove", systemImage: "minus.circle")
                        }
                    }
                }
            }
        }
        .overlay {
            if viewModel.movies.isEmpty {
                ContentUnavailableView(
                    "This list is empty",
                    systemImage: "film.stack",
                    description: Text("Open any movie and tap Add to List.")
                )
                .padding(.top, 120)
            }
        }
        .navigationTitle(list.name)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Edit") { viewModel.isEditing = true }
            }
        }
        .sheet(isPresented: $viewModel.isEditing) {
            ListEditorSheet(mode: .edit(list), repository: repository)
        }
        .errorAlert($viewModel.errorMessage)
    }
}

#if DEBUG
#Preview {
    NavigationStack {
        ListDetailView(list: PreviewData.sampleList, repository: PreviewData.repository)
    }
    .modelContainer(PreviewData.container)
}
#endif

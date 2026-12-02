import SwiftUI
import SwiftData

/// Sheet from the movie detail screen: tick the lists this movie belongs to.
struct AddToListSheet: View {
    private let repository: MovieRepository

    @Environment(\.dismiss) private var dismiss
    @Query(sort: \MovieList.name) private var lists: [MovieList]
    @State private var viewModel: AddToListViewModel

    init(summary: MovieSummary, detail: TMDBMovieDetail?, repository: MovieRepository) {
        self.repository = repository
        _viewModel = State(initialValue: AddToListViewModel(summary: summary, detail: detail, repository: repository))
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Button {
                        viewModel.isCreatingList = true
                    } label: {
                        Label("New List…", systemImage: "plus.circle.fill")
                    }
                }

                if !lists.isEmpty {
                    Section("Your Lists") {
                        ForEach(lists) { list in
                            Button {
                                viewModel.toggle(list)
                            } label: {
                                HStack {
                                    Text(list.emoji)
                                    Text(list.name)
                                        .foregroundStyle(Color.primary)
                                    Spacer()
                                    if viewModel.contains(list) {
                                        Image(systemName: "checkmark")
                                            .foregroundStyle(Color.accentColor)
                                            .bold()
                                    }
                                }
                            }
                            .accessibilityAddTraits(viewModel.contains(list) ? .isSelected : [])
                        }
                    }
                }
            }
            .navigationTitle("Add to List")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .sheet(isPresented: $viewModel.isCreatingList) {
                ListEditorSheet(mode: .create, repository: repository) { newList in
                    viewModel.didCreate(newList)
                }
            }
            .errorAlert($viewModel.errorMessage)
        }
        .presentationDetents([.medium, .large])
    }
}

#if DEBUG
#Preview {
    AddToListSheet(summary: PreviewData.summary, detail: nil, repository: PreviewData.repository)
        .modelContainer(PreviewData.container)
}
#endif

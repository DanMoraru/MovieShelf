import SwiftUI
import SwiftData

/// Lists tab: the user's own movie lists (create, rename, delete, open).
struct ListsView: View {
    let repository: MovieRepository

    @Query(sort: \MovieList.dateCreated, order: .reverse) private var lists: [MovieList]
    @State private var viewModel: ListsViewModel

    init(repository: MovieRepository) {
        self.repository = repository
        _viewModel = State(initialValue: ListsViewModel(repository: repository))
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(lists) { list in
                    NavigationLink(value: list) {
                        ListRow(list: list, subtitle: viewModel.subtitle(for: list))
                    }
                    .swipeActions(edge: .trailing) {
                        Button(role: .destructive) {
                            viewModel.confirmDelete(list)
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                        Button {
                            viewModel.startEditing(list)
                        } label: {
                            Label("Edit", systemImage: "pencil")
                        }
                        .tint(.orange)
                    }
                }
            }
            .overlay {
                if lists.isEmpty {
                    ContentUnavailableView {
                        Label("No lists yet", systemImage: "list.star")
                    } description: {
                        Text("Group movies into your own lists, like Date Night or Horror Month.")
                    } actions: {
                        Button("Create a List") { viewModel.startCreating() }
                            .buttonStyle(.borderedProminent)
                    }
                }
            }
            .navigationTitle("Lists")
            .navigationDestination(for: MovieList.self) { list in
                ListDetailView(list: list, repository: repository)
            }
            .navigationDestination(for: MovieSummary.self) { summary in
                MovieDetailView(summary: summary, repository: repository)
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        viewModel.startCreating()
                    } label: {
                        Label("New List", systemImage: "plus")
                    }
                }
            }
            .sheet(item: $viewModel.editorMode) { mode in
                ListEditorSheet(mode: mode, repository: repository)
            }
            .confirmationDialog(
                "Delete this list?",
                isPresented: $viewModel.isConfirmingDelete,
                titleVisibility: .visible,
                presenting: viewModel.listPendingDeletion
            ) { list in
                Button("Delete \"\(list.name)\"", role: .destructive) {
                    withAnimation { viewModel.deletePendingList() }
                }
            } message: { _ in
                Text("The movies stay on your shelf.")
            }
            .errorAlert($viewModel.errorMessage)
        }
    }
}

/// One list row: emoji, name and movie count.
struct ListRow: View {
    let list: MovieList
    let subtitle: String

    var body: some View {
        HStack(spacing: 12) {
            Text(list.emoji)
                .font(.title)
                .frame(width: 48, height: 48)
                .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 10))

            VStack(alignment: .leading, spacing: 2) {
                Text(list.name)
                    .font(.headline)
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
    }
}

#if DEBUG
#Preview {
    ListsView(repository: PreviewData.repository)
        .modelContainer(PreviewData.container)
}
#endif

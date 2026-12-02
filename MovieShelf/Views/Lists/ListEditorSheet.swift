import SwiftUI

/// Sheet for creating a new list or editing an existing one.
struct ListEditorSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: ListEditorViewModel

    /// Called with the saved list (used by "Add to List" to add the movie right away).
    private let onSave: (MovieList) -> Void

    private let emojiColumns = [GridItem(.adaptive(minimum: 44), spacing: 8)]

    init(mode: ListEditorMode, repository: MovieRepository, onSave: @escaping (MovieList) -> Void = { _ in }) {
        _viewModel = State(initialValue: ListEditorViewModel(mode: mode, repository: repository))
        self.onSave = onSave
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Name") {
                    TextField("e.g. Date Night", text: $viewModel.name)
                        .textInputAutocapitalization(.words)
                }

                Section("Icon") {
                    LazyVGrid(columns: emojiColumns, spacing: 8) {
                        ForEach(ListEditorViewModel.emojiChoices, id: \.self) { emoji in
                            Button {
                                viewModel.emoji = emoji
                            } label: {
                                Text(emoji)
                                    .font(.title2)
                                    .frame(width: 44, height: 44)
                                    .background(
                                        viewModel.emoji == emoji ? Color.accentColor.opacity(0.25) : Color.clear,
                                        in: RoundedRectangle(cornerRadius: 10)
                                    )
                            }
                            .buttonStyle(.plain)
                            .accessibilityAddTraits(viewModel.emoji == emoji ? .isSelected : [])
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section("Description (optional)") {
                    TextField("What's this list for?", text: $viewModel.notes, axis: .vertical)
                        .lineLimit(2...5)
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
                        if let list = viewModel.save() {
                            onSave(list)
                            dismiss()
                        }
                    }
                    .bold()
                    .disabled(!viewModel.canSave)
                }
            }
            .errorAlert($viewModel.errorMessage)
        }
        .presentationDetents([.medium, .large])
    }
}

#if DEBUG
#Preview {
    ListEditorSheet(mode: .create, repository: PreviewData.repository)
        .modelContainer(PreviewData.container)
}
#endif

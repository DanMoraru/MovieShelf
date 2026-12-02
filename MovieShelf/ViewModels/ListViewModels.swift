import Foundation
import Observation

/// Whether the list editor sheet is creating a new list or editing one.
enum ListEditorMode: Identifiable {
    case create
    case edit(MovieList)

    var id: AnyHashable {
        switch self {
        case .create: return AnyHashable("create")
        case .edit(let list): return AnyHashable(list.persistentModelID)
        }
    }
}

// MARK: - Lists tab

/// Lists tab logic: open the editor, confirm and perform deletes.
@MainActor
@Observable
final class ListsViewModel: ErrorReporting {
    var editorMode: ListEditorMode?
    var listPendingDeletion: MovieList?
    var errorMessage: String?

    private let repository: MovieRepository

    init(repository: MovieRepository) {
        self.repository = repository
    }

    /// Drives the delete confirmation dialog.
    var isConfirmingDelete: Bool {
        get { listPendingDeletion != nil }
        set { if !newValue { listPendingDeletion = nil } }
    }

    func startCreating() { editorMode = .create }
    func startEditing(_ list: MovieList) { editorMode = .edit(list) }
    func confirmDelete(_ list: MovieList) { listPendingDeletion = list }

    func deletePendingList() {
        guard let list = listPendingDeletion else { return }
        attempt { try repository.delete(list) }
        listPendingDeletion = nil
    }

    func subtitle(for list: MovieList) -> String {
        let count = list.movies.count
        return count == 1 ? "1 movie" : "\(count) movies"
    }
}

// MARK: - One list

/// List detail logic: show the list's movies and remove them from it.
@MainActor
@Observable
final class ListDetailViewModel: ErrorReporting {
    let list: MovieList
    var isEditing = false
    var errorMessage: String?

    private let repository: MovieRepository

    init(list: MovieList, repository: MovieRepository) {
        self.list = list
        self.repository = repository
    }

    var movies: [SavedMovie] { list.sortedMovies }

    var summaryText: String {
        let count = list.movies.count
        let movies = count == 1 ? "1 movie" : "\(count) movies"
        return "\(movies) · Created \(list.dateCreated.formatted(date: .abbreviated, time: .omitted))"
    }

    func remove(_ movie: SavedMovie) {
        attempt { try repository.remove(movie, from: list) }
    }
}

// MARK: - Create / edit sheet

/// Draft values for the list editor, plus validation and saving.
@MainActor
@Observable
final class ListEditorViewModel: ErrorReporting {
    static let emojiChoices = ["🎬", "🍿", "❤️", "😂", "😱", "👻", "🚀", "🧠", "🕵️", "🏆", "🌙", "📚"]

    let mode: ListEditorMode
    var name: String
    var emoji: String
    var notes: String
    var errorMessage: String?

    private let repository: MovieRepository

    init(mode: ListEditorMode, repository: MovieRepository) {
        self.mode = mode
        self.repository = repository
        switch mode {
        case .create:
            name = ""
            emoji = "🎬"
            notes = ""
        case .edit(let list):
            name = list.name
            emoji = list.emoji
            notes = list.notes
        }
    }

    var title: String {
        if case .create = mode { return "New List" }
        return "Edit List"
    }

    var canSave: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// Creates or updates the list. Returns it on success (nil on failure).
    func save() -> MovieList? {
        guard canSave else { return nil }
        var result: MovieList?
        attempt {
            switch mode {
            case .create:
                result = try repository.createList(name: name, emoji: emoji, notes: notes)
            case .edit(let list):
                try repository.updateList(list, name: name, emoji: emoji, notes: notes)
                result = list
            }
        }
        return result
    }
}

// MARK: - Add a movie to lists

/// "Add to List" sheet logic, opened from the movie detail screen.
@MainActor
@Observable
final class AddToListViewModel: ErrorReporting {
    let summary: MovieSummary
    let detail: TMDBMovieDetail?
    var isCreatingList = false
    var errorMessage: String?

    private let repository: MovieRepository

    init(summary: MovieSummary, detail: TMDBMovieDetail?, repository: MovieRepository) {
        self.summary = summary
        self.detail = detail
        self.repository = repository
    }

    func contains(_ list: MovieList) -> Bool {
        list.contains(tmdbID: summary.id)
    }

    /// Adds or removes the movie. A movie that isn't saved yet goes on the Watchlist first.
    func toggle(_ list: MovieList) {
        attempt {
            if contains(list) {
                if let movie = repository.savedMovie(tmdbID: summary.id) {
                    try repository.remove(movie, from: list)
                }
            } else {
                let movie: SavedMovie
                if let existing = repository.savedMovie(tmdbID: summary.id) {
                    movie = existing
                } else {
                    movie = try repository.saveMovie(summary, detail: detail, status: .watchlist)
                }
                try repository.add(movie, to: list)
            }
        }
    }

    /// A list created from this sheet gets the movie straight away.
    func didCreate(_ list: MovieList) {
        if !contains(list) {
            toggle(list)
        }
    }
}

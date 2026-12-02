import Foundation
import SwiftData

/// Creates the SwiftData container shared by the whole app.
enum DataController {
    /// Every @Model type the app stores.
    static let schema = Schema([SavedMovie.self, MovieList.self])

    @MainActor
    static func makeContainer(inMemory: Bool = false) -> ModelContainer {
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: inMemory)
        do {
            return try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            // Without storage the app can't work at all, so stop with a clear message.
            fatalError("Could not create the SwiftData container: \(error)")
        }
    }
}

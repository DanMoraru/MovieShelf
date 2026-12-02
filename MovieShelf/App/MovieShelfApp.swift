import SwiftUI
import SwiftData

@main
struct MovieShelfApp: App {
    private let container: ModelContainer
    private let repository: MovieRepository

    init() {
        let container = DataController.makeContainer()
        self.container = container
        self.repository = MovieRepository(context: container.mainContext)
    }

    var body: some Scene {
        WindowGroup {
            ContentView(repository: repository)
        }
        // Lets views use @Query to read SwiftData.
        .modelContainer(container)
    }
}

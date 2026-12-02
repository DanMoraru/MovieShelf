import SwiftUI

/// Root tab bar. Each tab owns its own NavigationStack.
struct ContentView: View {
    let repository: MovieRepository

    var body: some View {
        TabView {
            DiscoverView(repository: repository)
                .tabItem { Label("Discover", systemImage: "film") }

            LibraryView(repository: repository)
                .tabItem { Label("My Shelf", systemImage: "books.vertical") }

            ListsView(repository: repository)
                .tabItem { Label("Lists", systemImage: "list.star") }

            StatsView()
                .tabItem { Label("Stats", systemImage: "chart.bar.xaxis") }

            TheatersMapView()
                .tabItem { Label("Theaters", systemImage: "map") }
        }
    }
}

#if DEBUG
#Preview {
    ContentView(repository: PreviewData.repository)
        .modelContainer(PreviewData.container)
}
#endif

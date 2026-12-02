import SwiftUI
import SwiftData
import Charts

/// Stats tab: Swift Charts summaries of the user's viewing habits.
struct StatsView: View {
    @Query private var movies: [SavedMovie]
    @Query private var lists: [MovieList]

    var body: some View {
        // All the math lives in StatsViewModel; this view only draws it.
        let stats = StatsViewModel(movies: movies, listCount: lists.count)

        NavigationStack {
            Group {
                if stats.hasData {
                    ScrollView {
                        VStack(spacing: 16) {
                            summaryGrid(stats)
                            monthlyChart(stats)
                            ratingChart(stats)
                            genreChart(stats)
                        }
                        .padding()
                    }
                } else {
                    ContentUnavailableView(
                        "No stats yet",
                        systemImage: "chart.bar.xaxis",
                        description: Text("Mark movies as watched and rate them to see charts of your viewing habits.")
                    )
                }
            }
            .navigationTitle("Stats")
        }
    }

    // MARK: Sections

    private func summaryGrid(_ stats: StatsViewModel) -> some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            StatCard(title: "Watched", value: "\(stats.watched.count)", systemImage: "checkmark.circle.fill", tint: .green)
            StatCard(title: "On Watchlist", value: "\(stats.watchlistCount)", systemImage: "bookmark.fill", tint: .blue)
            StatCard(title: "Avg. Rating", value: stats.averageRatingText, systemImage: "star.fill", tint: .yellow)
            StatCard(title: "Hours Watched", value: stats.hoursWatchedText, systemImage: "clock.fill", tint: .purple)
        }
    }

    private func monthlyChart(_ stats: StatsViewModel) -> some View {
        ChartCard(title: "Movies Watched", subtitle: "Last 6 months") {
            Chart(stats.monthlyCounts) { item in
                BarMark(
                    x: .value("Month", item.month, unit: .month),
                    y: .value("Movies", item.count)
                )
                .foregroundStyle(Color.accentColor.gradient)
                .cornerRadius(4)
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: .month)) { _ in
                    AxisValueLabel(format: .dateTime.month(.abbreviated), centered: true)
                }
            }
            .chartYAxis {
                AxisMarks(position: .leading, values: .automatic(desiredCount: 4))
            }
            .frame(height: 200)
        }
    }

    private func ratingChart(_ stats: StatsViewModel) -> some View {
        ChartCard(title: "My Ratings", subtitle: "How you rate what you watch") {
            Chart(stats.ratingCounts) { item in
                BarMark(
                    x: .value("Rating", item.label),
                    y: .value("Movies", item.count)
                )
                .foregroundStyle(Color.yellow.gradient)
                .cornerRadius(4)
                .annotation(position: .top) {
                    if item.count > 0 {
                        Text("\(item.count)")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .chartYAxis {
                AxisMarks(position: .leading, values: .automatic(desiredCount: 4))
            }
            .frame(height: 180)
        }
    }

    private func genreChart(_ stats: StatsViewModel) -> some View {
        ChartCard(title: "Top Genres", subtitle: "Across watched movies") {
            if stats.genreCounts.isEmpty {
                Text("Open a watched movie's details to load its genres.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, minHeight: 80)
            } else {
                Chart(stats.genreCounts) { item in
                    SectorMark(
                        angle: .value("Movies", item.count),
                        innerRadius: .ratio(0.55),
                        angularInset: 1.5
                    )
                    .cornerRadius(4)
                    .foregroundStyle(by: .value("Genre", item.name))
                }
                .chartLegend(position: .bottom, alignment: .center, spacing: 12)
                .frame(height: 240)
            }
        }
    }
}

// MARK: - Building blocks

private struct StatCard: View {
    let title: String
    let value: String
    let systemImage: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Image(systemName: systemImage)
                .foregroundStyle(tint)
            Text(value)
                .font(.title2.bold())
                .monospacedDigit()
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 14))
        .accessibilityElement(children: .combine)
    }
}

private struct ChartCard<Content: View>: View {
    let title: String
    let subtitle: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.headline)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            content
        }
        .padding()
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 14))
    }
}

#if DEBUG
#Preview {
    StatsView()
        .modelContainer(PreviewData.container)
}
#endif

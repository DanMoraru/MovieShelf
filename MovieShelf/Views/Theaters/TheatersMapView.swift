import SwiftUI
import MapKit
import UIKit

/// Theaters tab: MapKit map of movie theaters near the user (or near the visible area).
struct TheatersMapView: View {
    @State private var viewModel = TheatersViewModel()
    @Environment(\.openURL) private var openURL

    var body: some View {
        NavigationStack {
            Map(position: $viewModel.position, selection: $viewModel.selection) {
                UserAnnotation()
                ForEach(viewModel.theaters, id: \.self) { theater in
                    Marker(item: theater)
                        .tint(.red)
                        .tag(theater)
                }
            }
            .mapStyle(.standard(pointsOfInterest: .excludingAll))
            .mapControls {
                MapUserLocationButton()
                MapCompass()
                MapScaleView()
            }
            .onMapCameraChange(frequency: .onEnd) { context in
                viewModel.visibleRegion = context.region
            }
            .safeAreaInset(edge: .bottom) {
                bottomPanel
            }
            .navigationTitle("Nearby Theaters")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.visible, for: .navigationBar)
            .onAppear { viewModel.start() }
            .onChange(of: viewModel.locationManager.authorizationStatus) {
                viewModel.handleAuthorizationChange()
            }
            .onChange(of: viewModel.locationManager.location) {
                viewModel.handleLocationUpdate()
            }
        }
    }

    // MARK: Bottom panel

    private var bottomPanel: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let theater = viewModel.selection {
                TheaterCard(
                    theater: theater,
                    distanceText: viewModel.distanceText(to: theater),
                    onDirections: { viewModel.openDirections(to: theater) },
                    onClose: { viewModel.selection = nil }
                )
            } else {
                HStack(spacing: 12) {
                    if viewModel.isSearching {
                        ProgressView()
                        Text("Finding theaters…")
                    } else {
                        Text(viewModel.statusText)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button {
                        Task { await viewModel.searchVisibleArea() }
                    } label: {
                        Label("Search Here", systemImage: "magnifyingglass")
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(viewModel.isSearching)
                }

                if viewModel.isLocationDenied {
                    Button {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            openURL(url)
                        }
                    } label: {
                        Label("Location is off. Turn it on in Settings to see theaters near you.",
                              systemImage: "location.slash")
                            .font(.caption)
                    }
                }
            }
        }
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
        .padding()
    }
}

// MARK: - Selected theater card

private struct TheaterCard: View {
    let theater: MKMapItem
    let distanceText: String?
    let onDirections: () -> Void
    let onClose: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(theater.name ?? "Movie Theater")
                        .font(.headline)
                    if let address = theater.theaterAddress {
                        Text(address)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }
                    if let distanceText {
                        Label(distanceText, systemImage: "location")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
                Button(action: onClose) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title2)
                        .foregroundStyle(.secondary)
                }
                .accessibilityLabel("Close")
            }

            HStack(spacing: 10) {
                Button(action: onDirections) {
                    Label("Directions", systemImage: "arrow.triangle.turn.up.right.diamond.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)

                if let url = theater.url {
                    Link(destination: url) {
                        Label("Website", systemImage: "safari")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                }

                if let phone = theater.phoneNumber,
                   let url = URL(string: "tel:\(phone.filter { $0.isNumber || $0 == "+" })") {
                    Link(destination: url) {
                        Image(systemName: "phone.fill")
                    }
                    .buttonStyle(.bordered)
                    .accessibilityLabel("Call")
                }
            }
        }
    }
}

#Preview {
    TheatersMapView()
}

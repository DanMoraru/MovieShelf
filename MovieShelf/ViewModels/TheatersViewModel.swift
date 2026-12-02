import Foundation
import MapKit
import Observation
import SwiftUI

/// Theaters tab logic: location permission, MapKit theater search, selection.
@MainActor
@Observable
final class TheatersViewModel {
    /// Used when location access is denied: downtown Montreal.
    static let fallbackRegion = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 45.5017, longitude: -73.5673),
        span: MKCoordinateSpan(latitudeDelta: 0.12, longitudeDelta: 0.12)
    )

    let locationManager = LocationManager()

    var position: MapCameraPosition = .userLocation(fallback: .region(TheatersViewModel.fallbackRegion))
    var visibleRegion: MKCoordinateRegion?
    var selection: MKMapItem?

    private(set) var theaters: [MKMapItem] = []
    private(set) var isSearching = false
    private(set) var statusMessage: String?
    private var didInitialSearch = false

    var isLocationDenied: Bool { locationManager.isDenied }
    var userLocation: CLLocation? { locationManager.location }

    var statusText: String {
        statusMessage ?? "\(theaters.count) theaters found"
    }

    // MARK: Lifecycle

    func start() {
        locationManager.requestLocation()
        handleAuthorizationChange()
    }

    /// No location permission: show and search the fallback area instead.
    func handleAuthorizationChange() {
        guard locationManager.isDenied, !didInitialSearch else { return }
        didInitialSearch = true
        position = .region(Self.fallbackRegion)
        Task { await searchTheaters(around: Self.fallbackRegion.center) }
    }

    /// First location fix: search around the user once.
    func handleLocationUpdate() {
        guard let location = locationManager.location, !didInitialSearch else { return }
        didInitialSearch = true
        Task { await searchTheaters(around: location.coordinate) }
    }

    // MARK: Search

    /// Searches the part of the map the user is looking at.
    func searchVisibleArea() async {
        let center = visibleRegion?.center
            ?? locationManager.location?.coordinate
            ?? Self.fallbackRegion.center
        await searchTheaters(around: center)
    }

    func searchTheaters(around center: CLLocationCoordinate2D) async {
        isSearching = true
        statusMessage = nil
        defer { isSearching = false }

        // 1) Apple's points-of-interest search filtered to movie theaters.
        let poiRequest = MKLocalPointsOfInterestRequest(center: center, radius: 15_000)
        poiRequest.pointOfInterestFilter = MKPointOfInterestFilter(including: [.movieTheater])
        var results = (try? await MKLocalSearch(request: poiRequest).start())?.mapItems ?? []

        // 2) Fall back to a plain text search if the category search finds nothing.
        if results.isEmpty {
            let textRequest = MKLocalSearch.Request()
            textRequest.naturalLanguageQuery = "movie theater"
            textRequest.resultTypes = .pointOfInterest
            textRequest.region = MKCoordinateRegion(center: center, latitudinalMeters: 30_000, longitudinalMeters: 30_000)
            results = (try? await MKLocalSearch(request: textRequest).start())?.mapItems ?? []
        }

        // Nearest first.
        let origin = CLLocation(latitude: center.latitude, longitude: center.longitude)
        theaters = results.sorted {
            origin.distance(to: $0.theaterCoordinate) < origin.distance(to: $1.theaterCoordinate)
        }
        selection = nil

        if theaters.isEmpty {
            statusMessage = "No theaters found here. Move the map and tap Search Here."
        }
    }

    // MARK: Formatting

    func distanceText(to theater: MKMapItem) -> String? {
        guard let userLocation else { return nil }
        let meters = userLocation.distance(to: theater.theaterCoordinate)
        return Measurement(value: meters, unit: UnitLength.meters)
            .formatted(.measurement(width: .abbreviated, usage: .road)) + " away"
    }

    func openDirections(to theater: MKMapItem) {
        theater.openInMaps(launchOptions: [
            MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeDefault,
        ])
    }
}

extension CLLocation {
    func distance(to coordinate: CLLocationCoordinate2D) -> CLLocationDistance {
        distance(from: CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude))
    }
}

extension MKMapItem {
    /// The theater's coordinate. (Named to avoid clashing with `MKMapItem.location` in newer SDKs.)
    var theaterCoordinate: CLLocationCoordinate2D { placemark.coordinate }

    var theaterAddress: String? { placemark.title }
}

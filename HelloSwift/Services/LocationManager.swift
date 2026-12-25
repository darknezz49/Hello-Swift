import CoreLocation
import Foundation
import MapKit
import Observation

struct ResolvedLocation {
    let latitude: Double
    let longitude: Double
    let name: String
}

@Observable
final class LocationManager: NSObject, CLLocationManagerDelegate {
    var isLocating = false
    var errorMessage: String?

    private let manager = CLLocationManager()
    private var continuation: CheckedContinuation<CLLocation, Error>?
    private var awaitingAuthorization = false

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
    }

    func fetchCurrentLocation() async -> ResolvedLocation? {
        errorMessage = nil
        isLocating = true
        defer { isLocating = false }

        do {
            let location = try await requestSingleLocation()
            let lat = location.coordinate.latitude
            let lng = location.coordinate.longitude
            let fallback = String(format: "%.4f, %.4f", lat, lng)
            let resolvedName = await reverseGeocode(location: location) ?? fallback
            return ResolvedLocation(latitude: lat, longitude: lng, name: resolvedName)
        } catch {
            errorMessage = error.localizedDescription
            return nil
        }
    }

    private func requestSingleLocation() async throws -> CLLocation {
        let status = manager.authorizationStatus
        switch status {
        case .denied, .restricted:
            throw LocationServiceError.permissionDenied
        case .notDetermined:
            awaitingAuthorization = true
            manager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse, .authorizedAlways:
            break
        @unknown default:
            break
        }

        return try await withCheckedThrowingContinuation { cont in
            self.continuation = cont
            if !awaitingAuthorization {
                self.manager.requestLocation()
            }
        }
    }

    private func reverseGeocode(location: CLLocation) async -> String? {
        guard let request = MKReverseGeocodingRequest(location: location) else {
            return nil
        }
        request.preferredLocale = Locale.current
        do {
            let mapItems = try await request.mapItems
            guard let first = mapItems.first else { return nil }
            if let short = first.address?.shortAddress, !short.isEmpty {
                return short
            }
            if let full = first.address?.fullAddress, !full.isEmpty {
                return full
            }
            if let city = first.addressRepresentations?.cityWithContext, !city.isEmpty {
                return city
            }
            return first.name
        } catch {
            return nil
        }
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        Task { @MainActor [weak self] in
            guard let self, self.awaitingAuthorization else { return }
            switch status {
            case .authorizedWhenInUse, .authorizedAlways:
                self.awaitingAuthorization = false
                self.manager.requestLocation()
            case .denied, .restricted:
                self.awaitingAuthorization = false
                self.continuation?.resume(throwing: LocationServiceError.permissionDenied)
                self.continuation = nil
            case .notDetermined:
                break
            @unknown default:
                break
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let latest = locations.last else { return }
        Task { @MainActor [weak self] in
            guard let self else { return }
            self.continuation?.resume(returning: latest)
            self.continuation = nil
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor [weak self] in
            guard let self else { return }
            self.continuation?.resume(throwing: LocationServiceError.locationFailed(error.localizedDescription))
            self.continuation = nil
        }
    }
}

enum LocationServiceError: LocalizedError {
    case permissionDenied
    case locationFailed(String)

    var errorDescription: String? {
        switch self {
        case .permissionDenied:
            return "需要定位权限才能获取位置，请在系统设置中允许访问位置"
        case .locationFailed:
            return "获取位置失败，请确保已开启定位服务"
        }
    }
}

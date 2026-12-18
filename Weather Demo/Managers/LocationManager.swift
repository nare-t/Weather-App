import CoreLocation
import Foundation

@MainActor
final class LocationManager: NSObject, CLLocationManagerDelegate {
    enum Failure: LocalizedError {
        case permissionDenied
        case unavailable

        var errorDescription: String? {
            switch self {
            case .permissionDenied:
                "Allow location access in Settings to see your local weather."
            case .unavailable:
                "Your location could not be determined. Try again."
            }
        }
    }

    private let manager = CLLocationManager()
    private var pendingLocation: CheckedContinuation<CLLocationCoordinate2D, any Error>?
    private var waitingForAuthorization = false

    var isAuthorized: Bool {
        switch manager.authorizationStatus {
        case .authorizedAlways, .authorizedWhenInUse: true
        default: false
        }
    }

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
    }

    func requestLocation() async throws -> CLLocationCoordinate2D {
        try await withCheckedThrowingContinuation { continuation in
            guard pendingLocation == nil else {
                continuation.resume(throwing: Failure.unavailable)
                return
            }

            pendingLocation = continuation
            if manager.authorizationStatus == .notDetermined {
                waitingForAuthorization = true
                manager.requestWhenInUseAuthorization()
            } else {
                requestAuthorizedLocation()
            }
        }
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        guard waitingForAuthorization, manager.authorizationStatus != .notDetermined else { return }
        waitingForAuthorization = false
        requestAuthorizedLocation()
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        if let location = locations.last(where: { $0.horizontalAccuracy >= 0 }) {
            finish(.success(location.coordinate))
        } else {
            finish(.failure(Failure.unavailable))
        }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        let isDenied = (error as? CLError)?.code == .denied
        finish(.failure(isDenied ? Failure.permissionDenied : Failure.unavailable))
    }

    private func requestAuthorizedLocation() {
        if isAuthorized {
            manager.requestLocation()
        } else {
            finish(.failure(Failure.permissionDenied))
        }
    }

    private func finish(_ result: Result<CLLocationCoordinate2D, any Error>) {
        let continuation = pendingLocation
        pendingLocation = nil
        waitingForAuthorization = false
        continuation?.resume(with: result)
    }
}

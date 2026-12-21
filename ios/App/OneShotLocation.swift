import CoreLocation

/// Asks for one approximate position at a time, used only to work out where the sun is.
final class OneShotLocation: NSObject, CLLocationManagerDelegate {
    typealias Completion = (Result<CLLocationCoordinate2D, Error>) -> Void
    private let manager = CLLocationManager()
    private var waiting: [Completion] = []

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
    }

    func request(_ completion: @escaping Completion) {
        waiting.append(completion)
        if waiting.count == 1 { proceed() }
    }

    private func proceed() {
        guard !waiting.isEmpty else { return }
        switch manager.authorizationStatus {
        case .notDetermined: manager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse, .authorizedAlways: manager.requestLocation()
        default: finish(.failure(CLError(.denied)))
        }
    }

    private func finish(_ result: Result<CLLocationCoordinate2D, Error>) {
        let completions = waiting
        waiting = []
        completions.forEach { $0(result) }
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        if manager.authorizationStatus != .notDetermined { proceed() }
    }
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        if let location = locations.last { finish(.success(location.coordinate)) }
    }
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) { finish(.failure(error)) }
}

import CoreLocation
import Observation

@MainActor @Observable
final class LocationRequest: NSObject, @preconcurrency CLLocationManagerDelegate {
    private(set) var pending = false
    var error: String?
    @ObservationIgnored private var completion: ((Place) -> Void)?
    @ObservationIgnored private lazy var manager: CLLocationManager = {
        let manager = CLLocationManager()
        manager.desiredAccuracy = kCLLocationAccuracyThreeKilometers
        manager.delegate = self
        return manager
    }()

    func locate(_ completion: @escaping (Place) -> Void) {
        self.completion = completion
        error = nil
        pending = true
        if manager.authorizationStatus == .notDetermined {
            manager.requestWhenInUseAuthorization()
        } else {
            requestIfAllowed()
        }
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        if pending { requestIfAllowed() }
    }

    private func requestIfAllowed() {
        switch manager.authorizationStatus {
        case .authorizedAlways, .authorizedWhenInUse: manager.requestLocation()
        case .notDetermined: break
        default: fail()
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let coord = locations.last?.coordinate else { fail(); return }
        completion?(Place(latitude: (coord.latitude * 100).rounded() / 100,
                          longitude: (coord.longitude * 100).rounded() / 100))
        completion = nil
        pending = false
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) { fail() }

    private func fail() {
        error = "Standort nicht verfügbar. Gib die Koordinaten manuell ein oder prüfe die Ortungsdienste."
        completion = nil
        pending = false
    }
}

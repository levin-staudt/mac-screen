import Foundation

struct Place: Codable, Equatable {
    var latitude: Double
    var longitude: Double

    static let berlin = Place(latitude: 52.52, longitude: 13.405)
    var valid: Bool { (-90...90).contains(latitude) && (-180...180).contains(longitude) }
    var name: String {
        self == .berlin ? "Berlin" : String(format: "%.2f°, %.2f°", latitude, longitude)
    }
}

/// Solar position approximation using a Julian date and the local solar noon.
/// All events are absolute dates, independent of DST and the system time zone.
struct SolarCycle {
    struct Event {
        let date: Date
        let rising: Bool
    }
    let next: Event?
    let isNight: Bool
    let warmth: Double
    let refresh: Date

    init(now: Date, place: Place) {
        let days = now.timeIntervalSince1970 / 86400 - 10957.5
        let day = (days + place.longitude / 360).rounded()
        let today = Self.events(day, place)
        let events = Self.events(day - 1, place).events + today.events + Self.events(day + 1, place).events
        next = events.first { $0.date > now }
        isNight = today.polarNight ?? (now < today.events[0].date || now >= today.events[1].date)
        let halfTransition = 900.0
        if let nearest = events.min(by: { abs($0.date.timeIntervalSince(now)) < abs($1.date.timeIntervalSince(now)) }),
           abs(nearest.date.timeIntervalSince(now)) < halfTransition {
            let progress = 0.5 + now.timeIntervalSince(nearest.date) / (2 * halfTransition)
            warmth = nearest.rising ? 1 - progress : progress
            refresh = min(now.addingTimeInterval(15), nearest.date.addingTimeInterval(halfTransition))
        } else {
            warmth = isNight ? 1 : 0
            refresh = min(next?.date.addingTimeInterval(-halfTransition + 1) ?? .distantFuture,
                          now.addingTimeInterval(12 * 3600))
        }
    }

    // The filter fades over 30 minutes. Appearance switches at the actual event.
    func nextRefresh(filter: Bool, appearance: Bool) -> Date? {
        guard filter || appearance else { return nil }
        guard appearance, let next else { return refresh }
        return filter ? min(refresh, next.date) : next.date
    }

    private static func events(_ day: Double, _ place: Place) -> (events: [Event], polarNight: Bool?) {
        let rad = Double.pi / 180
        let noon = day - place.longitude / 360
        let anomaly = (357.5291 + 0.98560028 * noon) * rad
        let center = 1.9148 * sin(anomaly) + 0.0200 * sin(2 * anomaly) + 0.0003 * sin(3 * anomaly)
        let longitude = anomaly + (center + 282.9372) * rad
        let declination = asin(sin(longitude) * sin(23.4397 * rad))
        let transit = noon + 0.0053 * sin(anomaly) - 0.0069 * sin(2 * longitude)
        let lat = place.latitude * rad
        let cosine = (sin(-0.833 * rad) - sin(lat) * sin(declination)) / (cos(lat) * cos(declination))
        guard abs(cosine) <= 1 else { return ([], cosine > 1) }
        let span = acos(cosine) / (2 * .pi)
        func date(_ offset: Double) -> Date {
            Date(timeIntervalSince1970: (10957.5 + transit + offset) * 86400)
        }
        return ([Event(date: date(-span), rising: true), Event(date: date(span), rising: false)], nil)
    }
}

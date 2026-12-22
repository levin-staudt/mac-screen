enum FilterMode: String, Codable, CaseIterable {
    case off = "Aus"
    case manual = "Manuell"
    // This value is part of the stored preferences from the first release.
    case solar = "Sonne"

    var title: String {
        switch self {
        case .off: "Aus"
        case .manual: "Manuell"
        case .solar: "Automatisch"
        }
    }
}

struct Preferences: Codable {
    var mode: FilterMode = .off
    var temperature = 3400.0
    var minutes = 60
    var display = false
    var place = Place.berlin
}

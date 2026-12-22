import Foundation
import ServiceManagement

enum FirstLaunch {
    private static let completedKey = "firstLaunchCompleted"

    /// Returns true only for explicit consent on a new installation.
    static func requestLoginItem(
        defaults: UserDefaults = .standard,
        status: SMAppService.Status,
        ask: () -> Bool
    ) -> Bool {
        guard !defaults.bool(forKey: completedKey) else { return false }
        // Older versions saved preferences but had no first-launch marker.
        let isNew = defaults.object(forKey: "settings") == nil && status == .notRegistered
        let accepted = isNew && ask()
        defaults.set(true, forKey: completedKey)
        return accepted
    }
}

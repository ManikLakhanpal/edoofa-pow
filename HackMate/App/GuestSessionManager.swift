import Foundation

/// Tracks whether the current app session is running in \"guest\" mode.
/// Guest mode means the user deliberately chose to browse without authenticating.
final class GuestSessionManager {
    static let shared = GuestSessionManager()

    private let userDefaultsKey = "isGuestSession"
    private let defaults: UserDefaults

    private init(userDefaults: UserDefaults = .standard) {
        self.defaults = userDefaults
    }

    var isGuest: Bool {
        return defaults.bool(forKey: userDefaultsKey)
    }

    func setGuest(_ isGuest: Bool) {
        defaults.set(isGuest, forKey: userDefaultsKey)
    }

    func clearGuest() {
        defaults.removeObject(forKey: userDefaultsKey)
    }
}


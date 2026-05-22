import Foundation

/// Lightweight shared view of the current session state used by UI controllers.
/// Sources of truth:
/// - Supabase session: whether the user is authenticated and their role.
/// - GuestSessionManager: whether the user explicitly chose to browse as guest.
final class SessionState {
    static let shared = SessionState()

    private(set) var isAuthenticated: Bool = false
    private(set) var currentRole: String? = nil

    private init() {}

    var isGuest: Bool {
        return GuestSessionManager.shared.isGuest && !isAuthenticated
    }

    var isParticipant: Bool {
        return isAuthenticated && currentRole != "organizer"
    }

    var isOrganizer: Bool {
        return isAuthenticated && currentRole == "organizer"
    }

    /// Refreshes the cached auth state from Supabase asynchronously.
    /// Call this at key entry points (e.g. on launch, after login/logout).
    func refreshFromSupabase() async {
        let loggedIn = await SupabaseManager.shared.isLoggedIn()
        await MainActor.run {
            self.isAuthenticated = loggedIn
        }
        if loggedIn {
            let role = await SupabaseManager.shared.currentUserRole()
            await MainActor.run {
                self.currentRole = role
            }
        } else {
            await MainActor.run {
                self.currentRole = nil
            }
        }
    }

    /// Convenience for updating state immediately after a known successful login.
    func markAuthenticated(role: String?) {
        isAuthenticated = true
        currentRole = role
        GuestSessionManager.shared.setGuest(false)
    }

    /// Convenience for updating state after a full logout.
    func markLoggedOut() {
        isAuthenticated = false
        currentRole = nil
    }
}


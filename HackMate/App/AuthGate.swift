import UIKit

/// Centralized helper for enforcing authentication from view controllers.
/// If the user is not authenticated, this presents the login flow as a page sheet.
enum AuthGate {

    /// Ensures the user is authenticated before executing `completion`.
    /// - Parameters:
    ///   - presentingVC: The view controller from which to present the sheet if needed.
    ///   - completion: Called immediately if already authenticated, or after a successful login.
    static func requireAuth(from presentingVC: UIViewController, completion: (() -> Void)? = nil) {
        // If we already have a valid session, proceed immediately.
        if SessionState.shared.isAuthenticated {
            completion?()
            return
        }

        // Present LoginViewController in a sheet.
        let storyboard = UIStoryboard(name: "Main", bundle: nil)
        guard let loginVC = storyboard.instantiateViewController(withIdentifier: "LoginViewController") as? LoginViewController else {
            return
        }

        // Configure a callback so the login screen can notify on success.
        loginVC.onAuthCompletion = {
            completion?()
        }

        let nav = UINavigationController(rootViewController: loginVC)
        nav.modalPresentationStyle = .pageSheet

        presentingVC.present(nav, animated: true)
    }
}


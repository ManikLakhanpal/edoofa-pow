//
//  SceneDelegate.swift
//  HackMate
//
//  Created by Manik Lakhanpal on 09/11/25.
//

import UIKit
import Supabase
import Auth

class SceneDelegate: UIResponder, UIWindowSceneDelegate {

    var window: UIWindow?

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession,
               options connectionOptions: UIScene.ConnectionOptions) {
        guard let windowScene = (scene as? UIWindowScene) else { return }
        
        let newWindow = UIWindow(windowScene: windowScene)
        let launchStoryboard = UIStoryboard(name: "LaunchScreen", bundle: nil)
        if let launchVC = launchStoryboard.instantiateInitialViewController() {
            newWindow.rootViewController = launchVC
        }
        newWindow.makeKeyAndVisible()
        self.window = newWindow

        // Check if Supabase has a valid cached session and route accordingly.
        Task {
            if await SupabaseManager.shared.isLoggedIn() {
                await syncUserOrOrganization()
                let role = await SupabaseManager.shared.currentUserRole()
                await MainActor.run {
                    SessionState.shared.markAuthenticated(role: role)
                    if role == "organizer" {
                        self.navigateToOrganizationTabs()
                    } else {
                        self.navigateToUserTabs()
                    }
                }
            } else {
                await MainActor.run {
                    SessionState.shared.markLoggedOut()
                    self.navigateToLogin()
                }
            }
        }
    }

    // MARK: - Deep Links

    func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) {
        guard let url = URLContexts.first?.url else { return }
        routeDeepLink(url: url)
    }

    func scene(_ scene: UIScene, continue userActivity: NSUserActivity) {
        guard userActivity.activityType == NSUserActivityTypeBrowsingWeb,
              let url = userActivity.webpageURL else { return }
        routeDeepLink(url: url)
    }

    private func routeDeepLink(url: URL) {
        // Handle Supabase Auth redirects first
        // Check for custom scheme AND (host == forgot-password OR path containing forgot-password from web deep link)
        if (url.scheme == "hackmate.w16manik.ninja" && url.host == "forgot-password") || 
           (url.host == "hackmate.w16manik.ninja" && url.path.contains("forgot-password")) {
            Task {
                do {
                    // Try to exchange the token from the URL to establish a session
                    try await SupabaseManager.shared.client.auth.session(from: url)
                    await MainActor.run {
                        // Present the Reset Password screen
                        let resetVC = ResetPasswordViewController()
                        let navController = UINavigationController(rootViewController: resetVC)
                        navController.modalPresentationStyle = .pageSheet
                        if let topVC = self.topMostViewController(from: self.window?.rootViewController) {
                            topVC.present(navController, animated: true)
                        } else {
                            self.window?.rootViewController = navController
                            self.window?.makeKeyAndVisible()
                        }
                    }
                } catch {
                    print("⚠️ Token exchange failed: \(error)")
                }
            }
            return
        }

        // Custom scheme fallback
        if url.scheme == "hackmate.w16manik.ninja" && url.host == "hackathons" {
            let idString = url.pathComponents.dropFirst().first
            routeToHackathon(idString: idString)
        }
        
        // Universal link parsing
        if url.host == "hackmate.w16manik.ninja" && url.pathComponents.count >= 3 && url.pathComponents[1] == "hackathon" {
            let idString = url.pathComponents[2]
            routeToHackathon(idString: idString)
        }
    }

    private func routeToHackathon(idString: String?) {
        guard let idString else {
            showDebugAlert(title: "Deep Link Error", message: "No id string found in URL path.")
            return
        }
        guard let hackathonId = UUID(uuidString: idString) else {
            showDebugAlert(title: "Deep Link Error", message: "Invalid UUID format: \(idString)")
            return
        }

        Task {
            var hackathon = HackathonDataModel.shared.getHackathon(by: hackathonId)
            var fetchError: String? = nil
            if hackathon == nil {
                // Ensure cache is populated before looking up by id.
                do {
                    try await HackathonDataModel.shared.fetchHackathonsFromSupabase()
                    hackathon = HackathonDataModel.shared.getHackathon(by: hackathonId)
                } catch {
                    fetchError = error.localizedDescription
                }
            }

            guard let hackathon else {
                let errorMsg = fetchError ?? "Hackathon not found in database for ID: \(hackathonId.uuidString)"
                await MainActor.run {
                    showDebugAlert(title: "Hackathon Not Found", message: errorMsg)
                }
                return
            }

            await MainActor.run {
                let storyboard = UIStoryboard(name: "Home", bundle: nil)
                guard let detailsVC = storyboard.instantiateViewController(withIdentifier: "HackathonDetailsViewController") as? HackathonDetailsViewController else {
                    showDebugAlert(title: "Error", message: "Could not instantiate HackathonDetailsViewController.")
                    return
                }
                detailsVC.hackathon = hackathon

                let navController = UINavigationController(rootViewController: detailsVC)
                navController.modalPresentationStyle = .fullScreen

                if let topVC = self.topMostViewController(from: self.window?.rootViewController) {
                    topVC.present(navController, animated: true)
                } else {
                    self.window?.rootViewController = navController
                    self.window?.makeKeyAndVisible()
                }
            }
        }
    }

    private func showDebugAlert(title: String, message: String) {
        DispatchQueue.main.async {
            let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "OK", style: .default, handler: nil))
            if let topVC = self.topMostViewController(from: self.window?.rootViewController) {
                topVC.present(alert, animated: true)
            }
        }
    }

    private func topMostViewController(from vc: UIViewController?) -> UIViewController? {
        guard let vc else { return nil }
        if let presented = vc.presentedViewController {
            return topMostViewController(from: presented)
        }
        if let nav = vc as? UINavigationController {
            return topMostViewController(from: nav.visibleViewController)
        }
        if let tab = vc as? UITabBarController {
            return topMostViewController(from: tab.selectedViewController)
        }
        return vc
    }

    // MARK: - Sync

    private func syncUserOrOrganization() async {
        guard let authId = await SupabaseManager.shared.currentAuthUserId(),
              let email = await SupabaseManager.shared.currentUserInfo()?.email else { return }
        let role = await SupabaseManager.shared.currentUserRole()
        do {
            if role == "organizer" {
                let orgName = await SupabaseManager.shared.metadataString(for: "organization_name") ?? ""
                let contactEmail = await SupabaseManager.shared.metadataString(for: "contact_email") ?? email
                let desc = await SupabaseManager.shared.metadataString(for: "description")
                let website = await SupabaseManager.shared.metadataString(for: "website")
                let github = await SupabaseManager.shared.metadataString(for: "github")
                let linkedin = await SupabaseManager.shared.metadataString(for: "linkedin")
                let twitter = await SupabaseManager.shared.metadataString(for: "twitter")
                let (org, _) = try await SupabaseDataService.shared.syncOrganizer(authUserId: authId, email: email, organizationName: orgName, contactEmail: contactEmail, description: desc, website: website, github: github, linkedin: linkedin, twitter: twitter)
                await MainActor.run {
                    OrganizationDataModel.shared.setCurrentOrganization(org)
                }
            } else {
                let fullName = await SupabaseManager.shared.metadataString(for: "full_name") ?? ""
                let username = await SupabaseManager.shared.metadataString(for: "username") ?? ""
                let bio = await SupabaseManager.shared.metadataString(for: "bio")
                let skills = await SupabaseManager.shared.metadataStringArray(for: "skills") ?? []
                let github = await SupabaseManager.shared.metadataString(for: "github")
                let linkedin = await SupabaseManager.shared.metadataString(for: "linkedin")
                let twitter = await SupabaseManager.shared.metadataString(for: "twitter")
                let (user, _) = try await SupabaseDataService.shared.syncParticipant(authUserId: authId, email: email, fullName: fullName, username: username, bio: bio, skills: skills, github: github, linkedin: linkedin, twitter: twitter)
                await MainActor.run {
                    UserDataModel.shared.setCurrentUser(user)
                }
            }
        } catch {
            print("⚠️ Sync failed: \(error)")
        }
    }

    // MARK: - Navigation Helpers

    private func navigateToUserTabs() {
        let storyboard = UIStoryboard(name: "Main", bundle: nil)
        if let vc = storyboard.instantiateViewController(withIdentifier: "UserTabs") as? UITabBarController {
            vc.modalPresentationStyle = .fullScreen
            window?.rootViewController = vc
            window?.makeKeyAndVisible()
        }
    }

    private func navigateToOrganizationTabs() {
        let storyboard = UIStoryboard(name: "Main", bundle: nil)
        if let vc = storyboard.instantiateViewController(withIdentifier: "OrganizationTabs") as? UITabBarController {
            vc.modalPresentationStyle = .fullScreen
            window?.rootViewController = vc
            window?.makeKeyAndVisible()
        }
    }

    private func navigateToLogin() {
        let storyboard = UIStoryboard(name: "Main", bundle: nil)
        if let vc = storyboard.instantiateInitialViewController() {
            vc.modalPresentationStyle = .fullScreen
            window?.rootViewController = vc
            window?.makeKeyAndVisible()
        }
    }

    // MARK: - UIWindowSceneDelegate stubs

    func sceneDidDisconnect(_ scene: UIScene) {}
    func sceneDidBecomeActive(_ scene: UIScene) {}
    func sceneWillResignActive(_ scene: UIScene) {}
    func sceneWillEnterForeground(_ scene: UIScene) {}
    func sceneDidEnterBackground(_ scene: UIScene) {}
}

//
//  SettingsViewController.swift
//  HackMate
//
//  Created by Ankit Bansal on 19/11/25.
//

import UIKit
import Supabase

class SettingsViewController: UIViewController {
    
    // MARK: - IBOutlets
    @IBOutlet weak var tableView: UITableView!
    
    // MARK: - Properties
    private var user: User?
    
    private enum SettingsSection: Int, CaseIterable {
        case account
        case preferences
        case notifications
        case privacy
        case help
        case actions
        
        var title: String {
            switch self {
            case .account: return "ACCOUNT"
            case .preferences: return "PREFERENCES"
            case .notifications: return "NOTIFICATIONS"
            case .privacy: return "PRIVACY & SECURITY"
            case .help: return "HELP & SUPPORT"
            case .actions: return ""
            }
        }
    }
    
    private enum AccountRow: Int, CaseIterable {
        case editProfile
        case changePassword
        
        var title: String {
            switch self {
            case .editProfile: return "Edit Profile"
            case .changePassword: return "Change Password"
            }
        }
    }
    
    private enum PreferencesRow: Int, CaseIterable {
        case autoAddToCalendar
        
        var title: String {
            switch self {
            case .autoAddToCalendar: return "Auto-Add to Calendar"
            }
        }
    }
    
    private enum NotificationRow: Int, CaseIterable {
        case pushNotifications
        case emailNotifications
        
        var title: String {
            switch self {
            case .pushNotifications: return "Push Notifications"
            case .emailNotifications: return "Email Notifications"
            }
        }
    }
    
    private enum PrivacyRow: Int, CaseIterable {
        case profileVisibility
        
        var title: String {
            switch self {
            case .profileVisibility: return "Profile Visibility"
            }
        }
        
        var subtitle: String {
            switch self {
            case .profileVisibility:
                let isPublic = UserDefaults.standard.bool(forKey: "profileIsPublic")
                return isPublic ? "Public" : "Private"
            }
        }
    }
    
    private enum HelpRow: Int, CaseIterable {
        case faq
        case contactSupport
        case termsAndPrivacy
        
        var title: String {
            switch self {
            case .faq: return "FAQ"
            case .contactSupport: return "Contact Support"
            case .termsAndPrivacy: return "Terms & Privacy Policy"
            }
        }
    }
    
    private enum ActionRow: Int, CaseIterable {
        case logout
        case deleteAccount
        
        var title: String {
            switch self {
            case .logout: return "Log Out"
            case .deleteAccount: return "Delete Account"
            }
        }
    }
    
    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        setupTableView()
        
        Task {
            if let info = await SupabaseManager.shared.currentUserInfo() {
                await MainActor.run {
                    self.user = User(fullName: info.fullName, username: info.username, password: "", email: info.email)
                    self.tableView.reloadData()
                }
            }
        }
    }
    
    // MARK: - Setup
    private func setupTableView() {
        title = "Settings"
        
        tableView.delegate = self
        tableView.dataSource = self
        tableView.backgroundColor = UIColor(red: 0.07, green: 0.07, blue: 0.13, alpha: 1.0)
        tableView.separatorStyle = .none
        tableView.contentInset = UIEdgeInsets(top: 0, left: 0, bottom: 20, right: 0)
    }
    
    // MARK: - Switch Actions
    @objc private func pushNotificationsSwitchChanged(_ sender: UISwitch) {
        UserDefaults.standard.set(sender.isOn, forKey: "pushNotificationsEnabled")
        
        if sender.isOn {
            requestNotificationPermission(switchControl: sender)
        }
    }
    
    @objc private func emailNotificationsSwitchChanged(_ sender: UISwitch) {
        UserDefaults.standard.set(sender.isOn, forKey: "emailNotificationsEnabled")
    }
    
    @objc private func profileVisibilitySwitchChanged(_ sender: UISwitch) {
        let isPublic = sender.isOn
        UserDefaults.standard.set(isPublic, forKey: "profileIsPublic")
        tableView.reloadRows(at: [IndexPath(row: 0, section: SettingsSection.privacy.rawValue)], with: .none)
    }
    
    @objc private func autoCalendarSwitchChanged(_ sender: UISwitch) {
        UserDefaults.standard.set(sender.isOn, forKey: "autoCalendarSyncEnabled")
    }
    
    private func requestNotificationPermission(switchControl: UISwitch) {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { granted, error in
            if !granted {
                DispatchQueue.main.async {
                    switchControl.isOn = false
                    self.showAlert(title: "Permission Denied", message: "Please enable notifications in Settings to receive push notifications.")
                }
            }
        }
    }
    
    // MARK: - Navigation & Actions
    private func handleEditProfile() {
        performSegue(withIdentifier: "settings-to-edit-segue", sender: nil)
    }
    
    private func handleChangePassword() {
        performSegue(withIdentifier: "settings-to-password-segue", sender: nil)
    }
    
    private func handleFAQ() {
        let alert = UIAlertController(
            title: "FAQ",
            message: "Q: How do I join a hackathon?\nA: Browse hackathons on the Home screen and tap Register.\n\nQ: How do I create a team?\nA: After registering, go to Teams and tap Create Team.\n\nQ: How do I submit my project?\nA: Open your hackathon, go to the Submissions tab, and tap Submit.",
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "Got it", style: .default))
        present(alert, animated: true)
    }
    
    private func handleContactSupport() {
        let email = "support@hackmate.app"
        let subject = "Support Request – HackMate"
        let body = user.map { "User: \($0.fullName) (@\($0.username))" } ?? ""
        let encodedSubject = subject.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? subject
        let encodedBody = body.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? body
        let mailURL = "mailto:\(email)?subject=\(encodedSubject)&body=\(encodedBody)"
        guard let url = URL(string: mailURL) else { return }
        UIApplication.shared.open(url)
    }
    
    private func handleTermsAndPrivacy() {
        openURL("https://hackmate.app/terms")
    }
    
    private func handleLogout() {
        let alert = UIAlertController(title: "Log Out", message: "Are you sure you want to log out?", preferredStyle: .alert)
        
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Log Out", style: .destructive) { _ in
            self.performLogout()
        })
        
        present(alert, animated: true)
    }
    
    private func handleDeleteAccount() {
        let alert = UIAlertController(
            title: "Delete Account",
            message: "This action cannot be undone. Please enter your password to confirm.",
            preferredStyle: .alert
        )
        
        alert.addTextField { textField in
            textField.placeholder = "Password"
            textField.isSecureTextEntry = true
        }
        
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Delete", style: .destructive) { _ in
            if let password = alert.textFields?.first?.text {
                self.verifyPasswordAndDelete(password: password)
            }
        })
        
        present(alert, animated: true)
    }
    
    private func verifyPasswordAndDelete(password: String) {
        guard let email = user?.email, !email.isEmpty else {
            showAlert(title: "Error", message: "No user logged in")
            return
        }

        setLoading(true)

        Task {
            do {
                // Sign out first to avoid session conflicts when re-authenticating
                // (signIn fails with "Invalid credentials" when already logged in, e.g. after password change)
                try? await SupabaseManager.shared.client.auth.signOut()

                // Re-authenticate to confirm the password is correct
                _ = try await SupabaseManager.shared.client.auth.signIn(email: email, password: password)

                // Permanently delete the user from auth.users (via Edge Function)
                try await SupabaseManager.shared.deleteAccount()

                try await SupabaseManager.shared.client.auth.signOut()

                await MainActor.run {
                    setLoading(false)
                    showAlert(title: "Account Deleted",
                              message: "Your account has been permanently deleted.")

                    // Redirect immediately after deletion (do not require tapping "OK").
                    SessionState.shared.markLoggedOut()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                        self.navigateToLogin()
                    }
                }
            } catch {
                await MainActor.run {
                    setLoading(false)
                    showAlert(title: "Error", message: error.localizedDescription)
                }
            }
        }
    }

    private func setLoading(_ loading: Bool) {
        view.isUserInteractionEnabled = !loading
    }
    
    // MARK: - Helper Methods
    private func openURL(_ urlString: String) {
        guard let url = URL(string: urlString) else { return }
        UIApplication.shared.open(url)
    }
    
    private func performLogout() {
        Task {
            do {
                try await SupabaseManager.shared.client.auth.signOut()
            } catch {
                print("⚠️ Supabase signOut error: \(error)")
            }
            await MainActor.run { navigateToLogin() }
        }
    }
    
    private func navigateToLogin() {
        let storyboard = UIStoryboard(name: "Main", bundle: nil)
        let loginVC = storyboard.instantiateViewController(withIdentifier: "LoginViewController")
        let navController = UINavigationController(rootViewController: loginVC)
        
        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let window = windowScene.windows.first else {
            print("⚠️ Error: Could not access window")
            return
        }
        
        UIView.transition(with: window, duration: 0.3, options: .transitionCrossDissolve, animations: {
            window.rootViewController = navController
        }, completion: nil)
        
        window.makeKeyAndVisible()
    }
    
    private func showAlert(title: String, message: String, completion: (() -> Void)? = nil) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in
            completion?()
        })
        present(alert, animated: true)
    }
}

// MARK: - UITableViewDataSource
extension SettingsViewController: UITableViewDataSource {
    func numberOfSections(in tableView: UITableView) -> Int {
        return SettingsSection.allCases.count
    }
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        guard let settingsSection = SettingsSection(rawValue: section) else { return 0 }
        
        switch settingsSection {
        case .account: return AccountRow.allCases.count
        case .preferences: return PreferencesRow.allCases.count
        case .notifications: return NotificationRow.allCases.count
        case .privacy: return PrivacyRow.allCases.count
        case .help: return HelpRow.allCases.count
        case .actions: return ActionRow.allCases.count
        }
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let settingsSection = SettingsSection(rawValue: indexPath.section) else {
            return UITableViewCell()
        }
        
        switch settingsSection {
        case .account:
            guard let row = AccountRow(rawValue: indexPath.row),
                  let cell = tableView.dequeueReusableCell(withIdentifier: "standardCell", for: indexPath) as? UITableViewCell else {
                return UITableViewCell()
            }
            cell.textLabel?.text = row.title
            return cell
            
        case .preferences:
            guard let row = PreferencesRow(rawValue: indexPath.row),
                  let cell = tableView.dequeueReusableCell(withIdentifier: "switchCell", for: indexPath) as? UITableViewCell else {
                return UITableViewCell()
            }
            
            cell.textLabel?.text = row.title
            
            // Find or create switch
            if let switchView = cell.contentView.viewWithTag(100) as? UISwitch {
                switchView.removeTarget(nil, action: nil, for: .allEvents)
                switchView.isOn = UserDefaults.standard.bool(forKey: "autoCalendarSyncEnabled")
                switchView.addTarget(self, action: #selector(autoCalendarSwitchChanged(_:)), for: .valueChanged)
            } else {
                for subview in cell.contentView.subviews {
                    if let switchView = subview as? UISwitch {
                        switchView.tag = 100
                        switchView.removeTarget(nil, action: nil, for: .allEvents)
                        switchView.isOn = UserDefaults.standard.bool(forKey: "autoCalendarSyncEnabled")
                        switchView.addTarget(self, action: #selector(autoCalendarSwitchChanged(_:)), for: .valueChanged)
                        break
                    }
                }
            }
            
            return cell
            
        case .notifications:
            guard let row = NotificationRow(rawValue: indexPath.row),
                  let cell = tableView.dequeueReusableCell(withIdentifier: "switchCell", for: indexPath) as? UITableViewCell else {
                return UITableViewCell()
            }
            
            cell.textLabel?.text = row.title
            
            // Find or create switch
            if let switchView = cell.contentView.viewWithTag(100) as? UISwitch {
                switchView.removeTarget(nil, action: nil, for: .allEvents)
                let defaults = UserDefaults.standard
                switchView.isOn = row == .pushNotifications ? defaults.bool(forKey: "pushNotificationsEnabled") : defaults.bool(forKey: "emailNotificationsEnabled")
                let action = row == .pushNotifications ? #selector(pushNotificationsSwitchChanged(_:)) : #selector(emailNotificationsSwitchChanged(_:))
                switchView.addTarget(self, action: action, for: .valueChanged)
            } else {
                // Create switch from storyboard
                for subview in cell.contentView.subviews {
                    if let switchView = subview as? UISwitch {
                        switchView.tag = 100
                        switchView.removeTarget(nil, action: nil, for: .allEvents)
                        let defaults = UserDefaults.standard
                        switchView.isOn = row == .pushNotifications ? defaults.bool(forKey: "pushNotificationsEnabled") : defaults.bool(forKey: "emailNotificationsEnabled")
                        let action = row == .pushNotifications ? #selector(pushNotificationsSwitchChanged(_:)) : #selector(emailNotificationsSwitchChanged(_:))
                        switchView.addTarget(self, action: action, for: .valueChanged)
                        break
                    }
                }
            }
            
            return cell
            
        case .privacy:
            guard let row = PrivacyRow(rawValue: indexPath.row),
                  let cell = tableView.dequeueReusableCell(withIdentifier: "subtitleCell", for: indexPath) as? UITableViewCell else {
                return UITableViewCell()
            }
            
            // Configure title and subtitle
            for subview in cell.contentView.subviews {
                if let label = subview as? UILabel {
                    if label.font.pointSize == 17 { // Title label
                        label.text = row.title
                    } else { // Subtitle label
                        label.text = row.subtitle
                    }
                } else if let switchView = subview as? UISwitch {
                    switchView.tag = 100
                    switchView.removeTarget(nil, action: nil, for: .allEvents)
                    let isPublic = UserDefaults.standard.bool(forKey: "profileIsPublic")
                    switchView.isOn = isPublic
                    switchView.addTarget(self, action: #selector(profileVisibilitySwitchChanged(_:)), for: .valueChanged)
                }
            }
            
            return cell
            
        case .help:
            guard let row = HelpRow(rawValue: indexPath.row),
                  let cell = tableView.dequeueReusableCell(withIdentifier: "standardCell", for: indexPath) as? UITableViewCell else {
                return UITableViewCell()
            }
            cell.textLabel?.text = row.title
            return cell
            
        case .actions:
            guard let row = ActionRow(rawValue: indexPath.row),
                  let cell = tableView.dequeueReusableCell(withIdentifier: "actionCell", for: indexPath) as? UITableViewCell else {
                return UITableViewCell()
            }
            
            cell.textLabel?.text = row.title
            cell.textLabel?.font = UIFont.boldSystemFont(ofSize: 17)
            
            if row == .logout {
                // Log Out - same background as standard cells with blue text
                cell.textLabel?.textColor = UIColor(red: 0.30, green: 0.35, blue: 0.76, alpha: 1.0) // Blue text
                cell.contentView.backgroundColor = UIColor(red: 0.10, green: 0.11, blue: 0.19, alpha: 1.0) // Same as standard cells
                cell.backgroundColor = UIColor(red: 0.10, green: 0.11, blue: 0.19, alpha: 1.0)
            } else {
                // Delete Account - Semi-transparent red background with red text
                cell.textLabel?.textColor = UIColor(red: 0.96, green: 0.26, blue: 0.21, alpha: 1.0) // Red text
                cell.contentView.backgroundColor = UIColor(red: 0.96, green: 0.26, blue: 0.21, alpha: 0.2) // 20% transparent red
                cell.backgroundColor = UIColor(red: 0.96, green: 0.26, blue: 0.21, alpha: 0.2)
            }
            
            // Ensure rounded corners
            cell.layer.cornerRadius = 12
            cell.clipsToBounds = true
            
            return cell
        }
    }
    
    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        guard let settingsSection = SettingsSection(rawValue: section) else { return nil }
        return settingsSection.title.isEmpty ? nil : settingsSection.title
    }
}

// MARK: - UITableViewDelegate
extension SettingsViewController: UITableViewDelegate {
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        guard let settingsSection = SettingsSection(rawValue: indexPath.section) else { return }
        
        switch settingsSection {
        case .account:
            guard let row = AccountRow(rawValue: indexPath.row) else { return }
            switch row {
            case .editProfile: handleEditProfile()
            case .changePassword: handleChangePassword()
            }
            
        case .notifications, .privacy, .preferences:
            return // Handled by switches
            
        case .help:
            guard let row = HelpRow(rawValue: indexPath.row) else { return }
            switch row {
            case .faq: handleFAQ()
            case .contactSupport: handleContactSupport()
            case .termsAndPrivacy: handleTermsAndPrivacy()
            }
            
        case .actions:
            guard let row = ActionRow(rawValue: indexPath.row) else { return }
            switch row {
            case .logout: handleLogout()
            case .deleteAccount: handleDeleteAccount()
            }
        }
        
        tableView.deselectRow(at: indexPath, animated: true)
    }
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        guard let settingsSection = SettingsSection(rawValue: indexPath.section) else { return 56 }
        return settingsSection == .privacy ? 76 : 56
    }
    
    func tableView(_ tableView: UITableView, heightForHeaderInSection section: Int) -> CGFloat {
        guard let settingsSection = SettingsSection(rawValue: section) else { return 0 }
        return settingsSection.title.isEmpty ? 20 : 40
    }
    
    func tableView(_ tableView: UITableView, heightForFooterInSection section: Int) -> CGFloat {
        return 12
    }
    
    func tableView(_ tableView: UITableView, viewForHeaderInSection section: Int) -> UIView? {
        guard let settingsSection = SettingsSection(rawValue: section) else { return nil }
        
        if settingsSection.title.isEmpty {
            let headerView = UIView()
            headerView.backgroundColor = .clear
            return headerView
        }
        
        let headerView = UIView()
        headerView.backgroundColor = .clear
        
        let label = UILabel()
        label.text = settingsSection.title
        label.font = UIFont.boldSystemFont(ofSize: 13)
        label.textColor = UIColor(white: 0.6, alpha: 1.0)
        label.translatesAutoresizingMaskIntoConstraints = false
        
        headerView.addSubview(label)
        
        NSLayoutConstraint.activate([
            label.leadingAnchor.constraint(equalTo: headerView.leadingAnchor, constant: 16),
            label.trailingAnchor.constraint(equalTo: headerView.trailingAnchor, constant: -16),
            label.bottomAnchor.constraint(equalTo: headerView.bottomAnchor, constant: -8)
        ])
        
        return headerView
    }
    
    func tableView(_ tableView: UITableView, viewForFooterInSection section: Int) -> UIView? {
        let footerView = UIView()
        footerView.backgroundColor = .clear
        return footerView
    }
    
    func tableView(_ tableView: UITableView, willDisplay cell: UITableViewCell, forRowAt indexPath: IndexPath) {
        // Add spacing between cells
        let verticalPadding: CGFloat = 6
        let maskLayer = CALayer()
        maskLayer.cornerRadius = 12
        maskLayer.backgroundColor = UIColor.black.cgColor
        maskLayer.frame = CGRect(x: cell.bounds.origin.x, y: cell.bounds.origin.y, width: cell.bounds.width, height: cell.bounds.height).insetBy(dx: 0, dy: verticalPadding/2)
        cell.layer.mask = maskLayer
    }
}

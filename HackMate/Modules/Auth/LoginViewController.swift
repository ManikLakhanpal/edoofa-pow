//
//  LoginViewController.swift
//  HackMate
//
//  Created by Manik Lakhanpal on 17/11/25.
//

import UIKit
import AuthenticationServices
import CryptoKit

class LoginViewController: UIViewController {

    // MARK: - IBOutlets
    @IBOutlet weak var emailTextField: UITextField!
    @IBOutlet weak var passwordTextField: UITextField!
    @IBOutlet weak var togglePasswordButton: UIButton!

    // MARK: - Properties
    private var isPasswordVisible = false
    private var currentAppleSignInNonce: String?
    /// Optional callback used when this controller is presented as an auth sheet.
    /// Called after a successful login so the presenting controller can retry the gated action.
    var onAuthCompletion: (() -> Void)?

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupTapGesture()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationItem.setHidesBackButton(true, animated: false)
    }

    // MARK: - Setup

    private func setupUI() {
        if let f = emailTextField    { styleTextField(f) }
        if let f = passwordTextField { styleTextField(f) }
        if togglePasswordButton != nil { updatePasswordVisibilityIcon() }
    }

    private func styleTextField(_ textField: UITextField) {
        textField.layer.borderWidth  = 1.0
        textField.layer.borderColor  = UIColor(white: 0.3, alpha: 0.5).cgColor
        textField.layer.cornerRadius = 12
        textField.clipsToBounds      = true

        let left = UIView(frame: CGRect(x: 0, y: 0, width: 16, height: textField.frame.height))
        textField.leftView     = left
        textField.leftViewMode = .always

        if textField != passwordTextField {
            let right = UIView(frame: CGRect(x: 0, y: 0, width: 16, height: textField.frame.height))
            textField.rightView     = right
            textField.rightViewMode = .always
        }

        textField.textColor = .white

        if let ph = textField.placeholder {
            textField.attributedPlaceholder = NSAttributedString(
                string: ph,
                attributes: [
                    .foregroundColor: UIColor(white: 0.6, alpha: 0.8),
                    .font: UIFont.systemFont(ofSize: 15)
                ]
            )
        }
        textField.font = UIFont.systemFont(ofSize: 15)
    }

    private func setupTapGesture() {
        let tap = UITapGestureRecognizer(target: self, action: #selector(dismissKeyboard))
        tap.cancelsTouchesInView = false
        view.addGestureRecognizer(tap)
    }

    @objc private func dismissKeyboard() { view.endEditing(true) }

    // MARK: - Password Toggle

    @IBAction func togglePasswordVisibility(_ sender: UIButton) {
        isPasswordVisible.toggle()
        passwordTextField?.isSecureTextEntry = !isPasswordVisible
        updatePasswordVisibilityIcon()
    }

    private func updatePasswordVisibilityIcon() {
        let name   = isPasswordVisible ? "eye.slash" : "eye"
        let config = UIImage.SymbolConfiguration(scale: .medium)
        togglePasswordButton?.setImage(UIImage(systemName: name, withConfiguration: config), for: .normal)
    }

    // MARK: - Email / Password Login

    @IBAction func loginButtonTapped(_ sender: UIButton) {
        view.endEditing(true)

        guard
            let email    = emailTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines), !email.isEmpty,
            let password = passwordTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines), !password.isEmpty
        else {
            showAlert(title: "Error", message: "Please enter both email and password")
            return
        }

        setLoading(true)

        Task {
            do {
                let role = try await SupabaseManager.shared.signIn(email: email, password: password)
                await syncUserOrOrganization(role: role)
                await MainActor.run {
                    SessionState.shared.markAuthenticated(role: role)
                    setLoading(false)
                    handlePostLogin(role: role)
                }
            } catch {
                await MainActor.run {
                    setLoading(false)
                    showAlert(title: "Login Failed", message: error.localizedDescription)
                }
            }
        }
    }

    // MARK: - Forgot Password

    /// Opens the in-app "Reset Password" flow.
    @IBAction func forgotPasswordTapped(_ sender: UIButton) {
        let resetVC = ForgotPasswordViewController()
        let navController = UINavigationController(rootViewController: resetVC)
        navController.modalPresentationStyle = .pageSheet
        if let sheet = navController.sheetPresentationController {
            sheet.detents = [.medium(), .large()]
        }
        present(navController, animated: true)
    }

    // MARK: - Guest Browsing

    /// Hook this up to a \"Continue as guest\" button in Interface Builder.
    @IBAction func continueAsGuestTapped(_ sender: UIButton) {
        view.endEditing(true)

        GuestSessionManager.shared.setGuest(true)
        SessionState.shared.markLoggedOut()

        navigateToUserTabs()
    }

    // MARK: - Sign in with Apple

    @IBAction func signInWithAppleTapped(_ sender: Any) {
        let provider  = ASAuthorizationAppleIDProvider()
        let request   = provider.createRequest()
        request.requestedScopes = [.fullName, .email]
        
        // Generate and attach a cryptographic nonce for additional security
        let nonce = randomNonceString()
        currentAppleSignInNonce = nonce
        request.nonce = sha256(nonce)

        let controller = ASAuthorizationController(authorizationRequests: [request])
        controller.delegate                    = self
        controller.presentationContextProvider = self
        controller.performRequests()
    }
    
    // MARK: - Apple Nonce Helpers
    
    /// Returns a random nonce string, following Apple sample code recommendations.
    private func randomNonceString(length: Int = 32) -> String {
        precondition(length > 0)
        let charset: [Character] =
            Array("0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._")
        var result = ""
        var remainingLength = length
        
        while remainingLength > 0 {
            var randoms = [UInt8](repeating: 0, count: 16)
            let errorCode = SecRandomCopyBytes(kSecRandomDefault, randoms.count, &randoms)
            if errorCode != errSecSuccess {
                fatalError("Unable to generate nonce. SecRandomCopyBytes failed with OSStatus \(errorCode)")
            }
            
            randoms.forEach { random in
                if remainingLength == 0 {
                    return
                }
                
                if random < charset.count {
                    result.append(charset[Int(random)])
                    remainingLength -= 1
                }
            }
        }
        
        return result
    }
    
    /// SHA256 helper used to hash the nonce before sending it in the Apple request.
    private func sha256(_ input: String) -> String {
        let inputData = Data(input.utf8)
        let hashed = SHA256.hash(data: inputData)
        return hashed.compactMap { String(format: "%02x", $0) }.joined()
    }

    // MARK: - Sync

    private func syncUserOrOrganization(role: String?) async {
        guard let authId = await SupabaseManager.shared.currentAuthUserId(),
              let email = await SupabaseManager.shared.currentUserInfo()?.email else { return }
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

    // MARK: - Post-Login Routing

    private func navigateAfterLogin(role: String?) {
        if role == "organizer" {
            navigateToOrganizationTabs()
        } else {
            navigateToUserTabs()
        }
    }

    /// Decides how to proceed after a successful login depending on presentation context.
    private func handlePostLogin(role: String?) {
        // If we're presented modally (e.g., as a sheet), prefer dismissing and notifying caller.
        if presentingViewController != nil && (presentingViewController is UINavigationController || navigationController?.presentingViewController != nil) {
            dismiss(animated: true) { [weak self] in
                self?.onAuthCompletion?()
            }
        } else {
            navigateAfterLogin(role: role)
        }
    }

    private func navigateToUserTabs() {
        let sb = UIStoryboard(name: "Main", bundle: nil)
        guard let vc = sb.instantiateViewController(withIdentifier: "UserTabs") as? UITabBarController else { return }
        setRootViewController(vc)
    }

    private func navigateToOrganizationTabs() {
        let sb = UIStoryboard(name: "Main", bundle: nil)
        guard let vc = sb.instantiateViewController(withIdentifier: "OrganizationTabs") as? UITabBarController else { return }
        setRootViewController(vc)
    }

    private func setRootViewController(_ vc: UIViewController) {
        guard
            let scene  = UIApplication.shared.connectedScenes.first as? UIWindowScene,
            let window = scene.windows.first
        else { return }
        UIView.transition(with: window, duration: 0.3, options: .transitionCrossDissolve) {
            window.rootViewController = vc
        }
        window.makeKeyAndVisible()
    }

    // MARK: - Loading State

    private func setLoading(_ loading: Bool) {
        view.isUserInteractionEnabled = !loading
    }

    // MARK: - Alert Helper

    private func showAlert(title: String, message: String) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
}

// MARK: - ASAuthorizationControllerDelegate

extension LoginViewController: ASAuthorizationControllerDelegate {

    func authorizationController(controller: ASAuthorizationController,
                                 didCompleteWithAuthorization authorization: ASAuthorization) {
        guard
            let credential    = authorization.credential as? ASAuthorizationAppleIDCredential,
            let identityToken = credential.identityToken,
            let tokenString   = String(data: identityToken, encoding: .utf8)
        else {
            showAlert(title: "Sign in with Apple", message: "Could not retrieve identity token.")
            return
        }

        setLoading(true)

        Task {
            do {
                let role = try await SupabaseManager.shared.signInWithApple(
                    idToken: tokenString,
                    nonce: currentAppleSignInNonce
                )
                if role != nil {
                    await syncUserOrOrganization(role: role)
                }
                // Clear nonce after use
                currentAppleSignInNonce = nil
                
                // If the user has no role yet (first time Apple sign-in), prefill email and send to role selection
                if role == nil {
                    if let email = await SupabaseManager.shared.currentUserInfo()?.email {
                        await MainActor.run { SignUpViewController.tempSignupEmail = email }
                    } else if let appleEmail = credential.email {
                        await MainActor.run { SignUpViewController.tempSignupEmail = appleEmail }
                    }
                    
                    await MainActor.run {
                        setLoading(false)
                        // Do NOT call markAuthenticated here; wait until profile setup completes
                        let storyboard = UIStoryboard(name: "Main", bundle: nil)
                        if let roleSelectionVC = storyboard.instantiateViewController(withIdentifier: "RoleSelectionViewController") as? RoleSelectionViewController {
                            roleSelectionVC.modalPresentationStyle = .fullScreen
                            self.present(roleSelectionVC, animated: true)
                        } else {
                            print("Error: Could not instantiate RoleSelectionViewController from Storyboard")
                        }
                    }
                } else {
                    await MainActor.run {
                        SessionState.shared.markAuthenticated(role: role)
                        setLoading(false)
                        handlePostLogin(role: role)
                    }
                }
            } catch {
                await MainActor.run {
                    setLoading(false)
                    showAlert(title: "Sign in with Apple Failed", message: error.localizedDescription)
                }
            }
        }
    }

    func authorizationController(controller: ASAuthorizationController,
                                 didCompleteWithError error: Error) {
        if (error as NSError).code != ASAuthorizationError.canceled.rawValue {
            showAlert(title: "Sign in with Apple", message: error.localizedDescription)
        }
    }
}

// MARK: - ASAuthorizationControllerPresentationContextProviding

extension LoginViewController: ASAuthorizationControllerPresentationContextProviding {
    func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
        return view.window!
    }
}

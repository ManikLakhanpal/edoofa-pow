//
//  SignUpViewController.swift
//  HackMate
//
//  Created by Manik Lakhanpal on 17/11/25.
//

import UIKit
import Supabase

class SignUpViewController: UIViewController {

    // MARK: - IBOutlets
    @IBOutlet weak var emailTextField: UITextField!
    @IBOutlet weak var passwordTextField: UITextField!
    @IBOutlet weak var confirmPasswordTextField: UITextField!
    @IBOutlet weak var togglePasswordButton: UIButton!
    @IBOutlet weak var toggleConfirmPasswordButton: UIButton!

    // MARK: - Properties
    private var isPasswordVisible        = false
    private var isConfirmPasswordVisible = false

    /// Temporary store used by profile-setup screens to know the signed-up email.
    static var tempSignupEmail: String?

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupTapGesture()
        navigationController?.navigationBar.largeTitleTextAttributes = [.foregroundColor: UIColor.white]
    }

    // MARK: - Navigation

    @IBAction func navigateToLogin(_ sender: UIButton) {
        navigationController?.popViewController(animated: true)
    }

    // MARK: - Sign Up

    @IBAction func signUpButtonTapped(_ sender: UIButton) {
        view.endEditing(true)

        guard
            let email           = emailTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines),           !email.isEmpty,
            let password        = passwordTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines),        !password.isEmpty,
            let confirmPassword = confirmPasswordTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines), !confirmPassword.isEmpty
        else {
            showAlert(title: "Error", message: "Please fill in all fields")
            return
        }

        // Basic email validation
        if !isValidEmail(email) {
            showAlert(title: "Error", message: "Please enter a valid email address")
            return
        }

        // Password match check
        if password != confirmPassword {
            showAlert(title: "Error", message: "Passwords do not match")
            return
        }

        // Minimum password length
        if password.count < 6 {
            showAlert(title: "Error", message: "Password must be at least 6 characters")
            return
        }

        setLoading(true)

        Task {
            do {
                let session = try await SupabaseManager.shared.client.auth.signUp(
                    email: email,
                    password: password
                )

                await MainActor.run {
                    setLoading(false)
                    // Store email so profile-setup screens can access it
                    SignUpViewController.tempSignupEmail = session.user.email
                    // Navigate to role selection (segue must exist in storyboard)
                    performSegue(withIdentifier: "toRoleSelection", sender: nil)
                }
            } catch {
                await MainActor.run {
                    setLoading(false)
                    showAlert(title: "Sign Up Failed", message: error.localizedDescription)
                }
            }
        }
    }

    // MARK: - Loading

    private func setLoading(_ loading: Bool) {
        view.isUserInteractionEnabled = !loading
    }

    // MARK: - Email Validation

    private func isValidEmail(_ email: String) -> Bool {
        let regex     = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,64}"
        let predicate = NSPredicate(format: "SELF MATCHES %@", regex)
        return predicate.evaluate(with: email)
    }

    // MARK: - UI Setup

    private func setupUI() {
        [emailTextField, passwordTextField, confirmPasswordTextField]
            .compactMap { $0 }
            .forEach { styleTextField($0) }

        if togglePasswordButton        != nil { updatePasswordVisibilityIcon() }
        if toggleConfirmPasswordButton != nil { updateConfirmPasswordVisibilityIcon() }
    }

    private func styleTextField(_ textField: UITextField) {
        textField.layer.borderWidth  = 1.0
        textField.layer.borderColor  = UIColor(white: 0.3, alpha: 0.5).cgColor
        textField.layer.cornerRadius = 12
        textField.clipsToBounds      = true
        textField.textColor          = .white

        let left = UIView(frame: CGRect(x: 0, y: 0, width: 16, height: textField.frame.height))
        textField.leftView     = left
        textField.leftViewMode = .always

        if textField != passwordTextField && textField != confirmPasswordTextField {
            let right = UIView(frame: CGRect(x: 0, y: 0, width: 16, height: textField.frame.height))
            textField.rightView     = right
            textField.rightViewMode = .always
        }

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

    // MARK: - Password Toggle Actions

    @IBAction func togglePasswordVisibility(_ sender: UIButton) {
        isPasswordVisible.toggle()
        passwordTextField?.isSecureTextEntry = !isPasswordVisible
        updatePasswordVisibilityIcon()
    }

    @IBAction func toggleConfirmPasswordVisibility(_ sender: UIButton) {
        isConfirmPasswordVisible.toggle()
        confirmPasswordTextField?.isSecureTextEntry = !isConfirmPasswordVisible
        updateConfirmPasswordVisibilityIcon()
    }

    private func updatePasswordVisibilityIcon() {
        let name   = isPasswordVisible ? "eye.slash" : "eye"
        let config = UIImage.SymbolConfiguration(scale: .medium)
        togglePasswordButton?.setImage(UIImage(systemName: name, withConfiguration: config), for: .normal)
    }

    private func updateConfirmPasswordVisibilityIcon() {
        let name   = isConfirmPasswordVisible ? "eye.slash" : "eye"
        let config = UIImage.SymbolConfiguration(scale: .medium)
        toggleConfirmPasswordButton?.setImage(UIImage(systemName: name, withConfiguration: config), for: .normal)
    }

    // MARK: - Alert Helper

    private func showAlert(title: String, message: String) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
}

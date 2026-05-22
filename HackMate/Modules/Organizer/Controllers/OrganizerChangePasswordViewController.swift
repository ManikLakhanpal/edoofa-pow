//
//  OrganizerChangePasswordViewController.swift
//  HackMate
//
//  Created by Ankit Bansal on 26/11/25.
//

import UIKit
import Supabase
class OrganizerChangePasswordViewController: UIViewController {
    
    // MARK: - IBOutlets
    @IBOutlet weak var currentPasswordTextField: UITextField!
    @IBOutlet weak var newPasswordTextField: UITextField!
    @IBOutlet weak var confirmPasswordTextField: UITextField!
    @IBOutlet weak var saveButton: UIButton!
    
    // MARK: - Properties
    private var organization: Organization?
    
    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        organization = OrganizationDataModel.shared.getCurrentOrganization()
        setupUI()
    }
    
    // MARK: - Setup
    private func setupUI() {
        title = "Change Password"
        
        // Style text fields
        [currentPasswordTextField, newPasswordTextField, confirmPasswordTextField].forEach { textField in
            styleTextField(textField)
        }
        
        // Style save button
        saveButton.layer.cornerRadius = 12
        saveButton.clipsToBounds = true
    }
    
    private func styleTextField(_ textField: UITextField?) {
        guard let textField = textField else { return }
        textField.layer.borderWidth = 1.0
        textField.layer.borderColor = UIColor(white: 0.3, alpha: 0.5).cgColor
        textField.layer.cornerRadius = 12
        textField.clipsToBounds = true
        textField.textColor = .white
        textField.isSecureTextEntry = true
        
        let paddingView = UIView(frame: CGRect(x: 0, y: 0, width: 16, height: textField.frame.height))
        textField.leftView = paddingView
        textField.leftViewMode = .always
        
        let rightPaddingView = UIView(frame: CGRect(x: 0, y: 0, width: 16, height: textField.frame.height))
        textField.rightView = rightPaddingView
        textField.rightViewMode = .always
        
        if let placeholder = textField.placeholder {
            textField.attributedPlaceholder = NSAttributedString(
                string: placeholder,
                attributes: [
                    .foregroundColor: UIColor(white: 0.6, alpha: 0.8),
                    .font: UIFont.systemFont(ofSize: 15)
                ]
            )
        }
        
        textField.font = UIFont.systemFont(ofSize: 15)
    }
    
    // MARK: - Actions
    @IBAction func saveButtonTapped(_ sender: UIButton) {
        guard var org = organization else { return }
        
        // Get input values
        guard let currentPassword = currentPasswordTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines),
              let newPassword = newPasswordTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines),
              let confirmPassword = confirmPasswordTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines) else {
            showAlert(title: "Error", message: "Please fill in all fields.")
            return
        }
        
        // Validate fields are not empty
        if currentPassword.isEmpty || newPassword.isEmpty || confirmPassword.isEmpty {
            showAlert(title: "Error", message: "Please fill in all fields.")
            return
        }
        
        // Validate new password length
        if newPassword.count < 6 {
            showAlert(title: "Error", message: "New password must be at least 6 characters long.")
            return
        }
        
        // Verify passwords match
        if newPassword != confirmPassword {
            showAlert(title: "Error", message: "New passwords do not match.")
            return
        }

        saveButton.isEnabled = false
        Task {
            do {
                guard let email = await SupabaseManager.shared.currentUserInfo()?.email else {
                    await MainActor.run {
                        saveButton.isEnabled = true
                        showAlert(title: "Error", message: "Please sign in again")
                    }
                    return
                }
                // Sign in with current password to establish session
                _ = try await SupabaseManager.shared.client.auth.signIn(email: email, password: currentPassword)
                // Update password in Supabase Auth
                try await SupabaseManager.shared.updatePassword(newPassword: newPassword)
                // Sign out and verify new password works (ensures update persisted)
                try? await SupabaseManager.shared.client.auth.signOut()
                _ = try await SupabaseManager.shared.client.auth.signIn(email: email, password: newPassword)
                await MainActor.run {
                    saveButton.isEnabled = true
                    showAlert(title: "Success", message: "Password changed successfully.") {
                        self.navigationController?.popViewController(animated: true)
                    }
                }
            } catch {
                await MainActor.run {
                    saveButton.isEnabled = true
                    let message = error.localizedDescription.contains("Invalid") || error.localizedDescription.contains("credentials")
                        ? "Password update may not have completed. If you can still sign in with your old password, please try changing it again."
                        : error.localizedDescription
                    showAlert(title: "Error", message: message)
                }
            }
        }
    }
    
    // MARK: - Helper Methods
    @objc private func dismissKeyboard() {
        view.endEditing(true)
    }
    
    private func showAlert(title: String, message: String, completion: (() -> Void)? = nil) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in
            completion?()
        })
        present(alert, animated: true)
    }
}

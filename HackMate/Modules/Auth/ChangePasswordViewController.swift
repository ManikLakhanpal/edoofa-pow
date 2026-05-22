//
//  ChangePasswordViewController.swift
//  HackMate
//
//  Created by Manik Lakhanpal on 23/11/25.
//

import UIKit
import Supabase

class ChangePasswordViewController: UIViewController {

    // MARK: - Outlets
    @IBOutlet weak var scrollView: UIScrollView!
    @IBOutlet weak var currentPasswordTextField: UITextField!
    @IBOutlet weak var newPasswordTextField: UITextField!
    @IBOutlet weak var confirmPasswordTextField: UITextField!
    @IBOutlet weak var saveButton: UIButton!
    
    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupKeyboardHandling()
    }
    
    // MARK: - Setup
    private func setupUI() {
        title = "Change Password"
        
        // Configure text fields
        configureTextField(currentPasswordTextField)
        configureTextField(newPasswordTextField)
        configureTextField(confirmPasswordTextField)
        
        // Configure button
        saveButton.layer.cornerRadius = 12
        saveButton.layer.masksToBounds = true
    }
    
    private func configureTextField(_ textField: UITextField) {
        textField.layer.cornerRadius = 12
        textField.layer.masksToBounds = true
        
        // Add padding
        let paddingView = UIView(frame: CGRect(x: 0, y: 0, width: 16, height: textField.frame.height))
        textField.leftView = paddingView
        textField.leftViewMode = .always
    }
    
    // MARK: - Actions
    @IBAction func saveButtonTapped(_ sender: UIButton) {
        guard let currentPassword = currentPasswordTextField.text, !currentPassword.isEmpty,
              let newPassword = newPasswordTextField.text, !newPassword.isEmpty,
              let confirmPassword = confirmPasswordTextField.text, !confirmPassword.isEmpty else {
            showAlert(title: "Error", message: "Please fill in all fields")
            return
        }
        
        guard newPassword == confirmPassword else {
            showAlert(title: "Error", message: "New passwords do not match")
            return
        }
        
        saveButton.isEnabled = false
        Task {
            guard let email = await SupabaseManager.shared.currentUserInfo()?.email else {
                await MainActor.run {
                    saveButton.isEnabled = true
                    showAlert(title: "Error", message: "Please sign in again")
                }
                return
            }
            do {
                // Sign in with current password to establish session
                _ = try await SupabaseManager.shared.client.auth.signIn(email: email, password: currentPassword)
                // Update password in Supabase Auth
                try await SupabaseManager.shared.updatePassword(newPassword: newPassword)
                // Sign out and verify new password works (ensures update persisted)
                try? await SupabaseManager.shared.client.auth.signOut()
                _ = try await SupabaseManager.shared.client.auth.signIn(email: email, password: newPassword)
                await MainActor.run {
                    saveButton.isEnabled = true
                    showAlert(title: "Success", message: "Password updated successfully") { [weak self] in
                        self?.navigationController?.popViewController(animated: true)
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
    
    private func showAlert(title: String, message: String, completion: (() -> Void)? = nil) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in
            completion?()
        })
        present(alert, animated: true)
    }
    
    // MARK: - Keyboard Handling
    private func setupKeyboardHandling() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(keyboardWillShow),
            name: UIResponder.keyboardWillShowNotification,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(keyboardWillHide),
            name: UIResponder.keyboardWillHideNotification,
            object: nil
        )
        
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(dismissKeyboard))
        tapGesture.cancelsTouchesInView = false
        view.addGestureRecognizer(tapGesture)
    }
    
    @objc private func keyboardWillShow(_ notification: Notification) {
        guard let userInfo = notification.userInfo,
              let keyboardFrame = userInfo[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else {
            return
        }
        
        let contentInsets = UIEdgeInsets(top: 0, left: 0, bottom: keyboardFrame.height, right: 0)
        scrollView.contentInset = contentInsets
        scrollView.scrollIndicatorInsets = contentInsets
    }
    
    @objc private func keyboardWillHide(_ notification: Notification) {
        scrollView.contentInset = .zero
        scrollView.scrollIndicatorInsets = .zero
    }
    
    @objc private func dismissKeyboard() {
        view.endEditing(true)
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
    }
}

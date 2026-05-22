//
//  EditOrganizerProfileViewController.swift
//  HackMate
//
//  Created by Ankit Bansal on 26/11/25.
//

import UIKit
import PhotosUI

class EditOrganizerProfileViewController: UIViewController {
    
    // MARK: - IBOutlets
    @IBOutlet weak var scrollView: UIScrollView!
    @IBOutlet weak var logoImageView: UIImageView!
    @IBOutlet weak var editImageButton: UIButton?
    @IBOutlet weak var organizationNameTextField: UITextField!
    @IBOutlet weak var contactEmailTextField: UITextField!
    @IBOutlet weak var descriptionTextView: UITextView!
    @IBOutlet weak var websiteTextField: UITextField!
    @IBOutlet weak var githubTextField: UITextField!
    @IBOutlet weak var linkedInTextField: UITextField!
    @IBOutlet weak var twitterTextField: UITextField!
    
    // MARK: - Properties
    private var organization: Organization?
    private var imagePickerHelper: ImagePickerHelper?
    private var hasUnsavedChanges = false
    
    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        organization = OrganizationDataModel.shared.getCurrentOrganization()
        setupUI()
        setupKeyboardHandling()
        loadOrganizationData()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        logoImageView.layer.cornerRadius = logoImageView.bounds.width / 2
    }
    
    // MARK: - Setup
    private func setupUI() {
        title = "Edit Profile"
        
        // Add save button
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            title: "Save",
            style: .done,
            target: self,
            action: #selector(saveButtonTapped)
        )
        
        // Configure logo image view
        logoImageView.clipsToBounds = true
        logoImageView.contentMode = .scaleAspectFill
        logoImageView.backgroundColor = UIColor(white: 0.2, alpha: 1.0)
        
        // Configure edit button
        editImageButton?.layer.cornerRadius = 17.5
        editImageButton?.clipsToBounds = true
        editImageButton?.tintColor = .black
        
        // Style text fields
        [organizationNameTextField, contactEmailTextField, websiteTextField, 
         githubTextField, linkedInTextField, twitterTextField].forEach { textField in
            styleTextField(textField)
            textField?.addTarget(self, action: #selector(textFieldDidChange), for: .editingChanged)
        }
        
        // Style text view
        styleTextView(descriptionTextView)
        descriptionTextView.delegate = self
        
        // Add titles above fields
        addFieldTitles()
    }
    
    private func styleTextField(_ textField: UITextField?) {
        guard let textField = textField else { return }
        textField.layer.borderWidth = 1.0
        textField.layer.borderColor = UIColor(white: 0.3, alpha: 0.5).cgColor
        textField.layer.cornerRadius = 12
        textField.clipsToBounds = true
        textField.textColor = .white
        
        let paddingView = UIView(frame: CGRect(x: 0, y: 0, width: 16, height: textField.frame.height))
        textField.leftView = paddingView
        textField.leftViewMode = .always
        
        let rightPaddingView = UIView(frame: CGRect(x: 0, y: 0, width: 16, height: textField.frame.height))
        textField.rightView = rightPaddingView
        textField.rightViewMode = .always
        
        textField.font = UIFont.systemFont(ofSize: 15)
    }
    
    private func styleTextView(_ textView: UITextView) {
        textView.layer.borderWidth = 1.0
        textView.layer.borderColor = UIColor(white: 0.3, alpha: 0.5).cgColor
        textView.layer.cornerRadius = 12
        textView.clipsToBounds = true
        textView.textColor = .white
        textView.font = UIFont.systemFont(ofSize: 15)
        textView.textContainerInset = UIEdgeInsets(top: 12, left: 12, bottom: 12, right: 12)
    }
    
    private func addFieldTitles() {
        let fields: [(UIView, String)] = [
            (organizationNameTextField, "Organization Name"),
            (contactEmailTextField, "Contact Email"),
            (descriptionTextView, "Description"),
            (websiteTextField, "Website (optional)"),
            (githubTextField, "GitHub (optional)"),
            (linkedInTextField, "LinkedIn (optional)"),
            (twitterTextField, "Twitter (optional)")
        ]
        
        for (field, title) in fields {
            guard let superview = field.superview else { continue }
            
            // 1. Create the label
            let label = UILabel()
            label.text = title.uppercased()
            label.font = .systemFont(ofSize: 12, weight: .bold)
            label.textColor = UIColor(white: 0.6, alpha: 1.0)
            label.translatesAutoresizingMaskIntoConstraints = false
            superview.addSubview(label)
            
            // 2. Find and deactivate the existing top anchor for the field
            // The field is likely constrained to something above it with a constant of 12 or 32
            // We'll increase its distance to make room for the label
            let topConstraint = superview.constraints.first { constraint in
                return (constraint.firstItem as? UIView == field && constraint.firstAttribute == .top) ||
                       (constraint.secondItem as? UIView == field && constraint.secondAttribute == .top)
            }
            
            // Increase the space by adding 24 points to whatever distance it currently had
            if let constraint = topConstraint {
                constraint.constant += 24
            } else {
                // Fallback (shouldn't happen with our storyboard setup)
                print("Warning: Top constraint not found for \(title)")
            }
            
            // 3. Constrain the label directly above the field
            NSLayoutConstraint.activate([
                label.leadingAnchor.constraint(equalTo: field.leadingAnchor, constant: 4),
                label.bottomAnchor.constraint(equalTo: field.topAnchor, constant: -6)
            ])
            
            // 4. Update the placeholder to empty since we now have titles
            if let textField = field as? UITextField {
                textField.placeholder = nil
                textField.attributedPlaceholder = nil
            }
        }
    }
    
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
    
    // MARK: - Data Loading
    private func loadOrganizationData() {
        guard let org = organization else { return }
        
        organizationNameTextField.text = org.organizationName
        contactEmailTextField.text = org.contactEmail
        descriptionTextView.text = org.description
        websiteTextField.text = org.website
        githubTextField.text = org.github
        linkedInTextField.text = org.linkedIn
        twitterTextField.text = org.twitter
        
        // Load logo
        if let logoString = org.logo, !logoString.isEmpty {
            // Check if it's a filename in documents directory
            let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            let filePath = documentsPath.appendingPathComponent(logoString)
            
            if let image = UIImage(contentsOfFile: filePath.path) {
                logoImageView.image = image
            } else {
                logoImageView.image = UIImage(named: logoString) ?? UIImage(systemName: "person.circle.fill")
            }
        } else {
            logoImageView.image = UIImage(systemName: "person.circle.fill")
        }
    }
    
    
    // MARK: - Actions
    @IBAction func changePhotoButtonTapped(_ sender: UIButton) {
        imagePickerHelper = ImagePickerHelper(presentationController: self)
        imagePickerHelper?.presentImagePicker { [weak self] image in
            if let croppedImage = ImagePickerHelper.cropToCircle(image: image) {
                self?.logoImageView.image = croppedImage
                self?.hasUnsavedChanges = true
            }
        }
    }
    
    @IBAction func editImageButtonTapped(_ sender: UIButton) {
        imagePickerHelper = ImagePickerHelper(presentationController: self)
        imagePickerHelper?.presentImagePicker { [weak self] image in
            if let croppedImage = ImagePickerHelper.cropToCircle(image: image) {
                self?.logoImageView.image = croppedImage
                self?.hasUnsavedChanges = true
            }
        }
    }
    
    @objc private func saveButtonTapped() {
        guard var org = organization else { return }
        
        // Validate required fields
        guard let name = organizationNameTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines),
              !name.isEmpty else {
            showAlert(title: "Error", message: "Organization name is required.")
            return
        }
        
        guard let email = contactEmailTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines),
              !email.isEmpty else {
            showAlert(title: "Error", message: "Contact email is required.")
            return
        }
        
        // Validate email format
        if !OrganizationDataModel.shared.isValidEmail(email) {
            showAlert(title: "Error", message: "Please enter a valid email address.")
            return
        }
        
        // Update organization
        org.organizationName = name
        org.contactEmail = email
        org.description = normalizedOptionalText(descriptionTextView.text)
        org.website = normalizedOptionalText(websiteTextField.text)
        org.github = normalizedOptionalText(githubTextField.text)
        org.linkedIn = normalizedOptionalText(linkedInTextField.text)
        org.twitter = normalizedOptionalText(twitterTextField.text)
        
        // Save logo image if it has been changed
        if let image = logoImageView.image, hasUnsavedChanges {
            // Save the image as a base64 string or to a file
            if let imageData = image.pngData() {
                let filename = "org_logo_\(org.id).png"
                let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
                let filePath = documentsPath.appendingPathComponent(filename)
                
                try? imageData.write(to: filePath)
                org.logo = filename
            }
        }
        
        Task {
            do {
                try await OrganizationDataModel.shared.updateOrganizationInSupabase(org)
                try await SupabaseManager.shared.saveOrganizerProfile(
                    organizationName: org.organizationName,
                    contactEmail: org.contactEmail,
                    description: org.description,
                    website: org.website,
                    github: org.github,
                    linkedin: org.linkedIn,
                    twitter: org.twitter
                )
                await MainActor.run {
                    OrganizationDataModel.shared.setCurrentOrganization(org)
                    hasUnsavedChanges = false
                    showAlert(title: "Success", message: "Profile updated successfully.") {
                        self.navigationController?.popViewController(animated: true)
                    }
                }
            } catch {
                await MainActor.run {
                    showAlert(title: "Error", message: error.localizedDescription)
                }
            }
        }
    }
    
    @objc private func textFieldDidChange() {
        hasUnsavedChanges = true
    }
    
    // MARK: - Keyboard Handling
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

    private func normalizedOptionalText(_ text: String?) -> String? {
        guard let trimmed = text?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty else {
            return nil
        }
        return trimmed
    }
    
    // MARK: - Helper Methods
    private func showAlert(title: String, message: String, completion: (() -> Void)? = nil) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in
            completion?()
        })
        present(alert, animated: true)
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
    }
}

// MARK: - UITextViewDelegate
extension EditOrganizerProfileViewController: UITextViewDelegate {
    func textViewDidChange(_ textView: UITextView) {
        hasUnsavedChanges = true
    }
}

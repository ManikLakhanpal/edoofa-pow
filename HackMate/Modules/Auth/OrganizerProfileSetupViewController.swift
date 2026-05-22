//
//  OrganizerProfileSetupViewController.swift
//  HackMate
//
//  Created by Manik Lakhanpal on 18/11/25.
//

import UIKit

class OrganizerProfileSetupViewController: UIViewController {
    
    // MARK: - IBOutlets
    @IBOutlet weak var scrollView: UIScrollView!
    @IBOutlet weak var profileImageView: UIImageView!
    @IBOutlet weak var editImageButton: UIButton!
    @IBOutlet weak var organizationNameTextField: UITextField!
    @IBOutlet weak var descriptionTextView: UITextView!
    @IBOutlet weak var websiteTextField: UITextField!
    @IBOutlet weak var githubTextField: UITextField!
    @IBOutlet weak var linkedinTextField: UITextField!
    @IBOutlet weak var twitterTextField: UITextField!
    @IBOutlet weak var officialEmailTextField: UITextField!
    @IBOutlet weak var contactEmailTextField: UITextField!
    @IBOutlet weak var verificationMessageLabel: UILabel!
    @IBOutlet weak var unverifiedLabel: UILabel!
    @IBOutlet weak var learnMoreButton: UIButton!
    @IBOutlet weak var continueButton: UIButton!
    
    // MARK: - Properties
    private var imagePickerHelper: ImagePickerHelper?
    private var selectedProfileImage: UIImage?
    private let descriptionPlaceholder = "Describe your organization"
    private var officialEmailErrorLabel: UILabel?
    
    // MARK: - Lifecycle Methods
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupKeyboardHandling()
    }
    
    // MARK: - Setup Methods
    private func setupUI() {
        // Configure profile image view
        profileImageView.layer.cornerRadius = 80
        profileImageView.clipsToBounds = true
        profileImageView.contentMode = .scaleAspectFill
        profileImageView.backgroundColor = UIColor(white: 0.2, alpha: 1.0)
        
        // Configure edit button
        editImageButton.layer.cornerRadius = 17.5
        editImageButton.clipsToBounds = true
        
        // Configure navigation bar
        navigationController?.navigationBar.prefersLargeTitles = true
        navigationController?.navigationBar.largeTitleTextAttributes = [.foregroundColor: UIColor.white]
        navigationController?.navigationBar.tintColor = .white
        
        resetProfileImageToDefault()
        
        // Description text view
        descriptionTextView.delegate = self
        descriptionTextView.layer.borderWidth = 1.0
        descriptionTextView.layer.borderColor = UIColor(white: 0.3, alpha: 0.5).cgColor
        descriptionTextView.layer.cornerRadius = 12
        descriptionTextView.clipsToBounds = true
        descriptionTextView.font = UIFont.systemFont(ofSize: 15)
        descriptionTextView.textContainerInset = UIEdgeInsets(top: 12, left: 12, bottom: 12, right: 12)
        setupDescriptionPlaceholder()

        // Style textfields explicitly so they remain readable in Light Mode.
        [
            organizationNameTextField,
            websiteTextField,
            githubTextField,
            linkedinTextField,
            twitterTextField,
            officialEmailTextField,
            contactEmailTextField
        ].compactMap { $0 }.forEach { styleTextField($0) }

        // Inline validation UX for the official email field.
        officialEmailTextField.addTarget(self, action: #selector(officialEmailDidChange), for: .editingChanged)
    }

    private func resetProfileImageToDefault() {
        guard let defaultImage = UIImage(systemName: "person.circle.fill") else { return }
        profileImageView.image = defaultImage
        profileImageView.tintColor = UIColor(white: 0.5, alpha: 1.0)
    }

    private func styleTextField(_ textField: UITextField) {
        textField.textColor = .white
        textField.font = UIFont.systemFont(ofSize: 15)

        // Apply a colored placeholder regardless of system Light/Dark appearance.
        let placeholderText = textField.placeholder ?? textField.attributedPlaceholder?.string ?? ""
        if !placeholderText.isEmpty {
            textField.attributedPlaceholder = NSAttributedString(
                string: placeholderText,
                attributes: [
                    .foregroundColor: UIColor(white: 0.6, alpha: 0.8),
                    .font: UIFont.systemFont(ofSize: 15)
                ]
            )
        }
    }
    
    private func setupDescriptionPlaceholder() {
        descriptionTextView.text = descriptionPlaceholder
        descriptionTextView.textColor = UIColor(white: 0.6, alpha: 0.8)
    }
    
    // MARK: - Button Actions
    @IBAction func editImageButtonTapped(_ sender: UIButton) {
        let sheet = UIAlertController(title: nil, message: nil, preferredStyle: .actionSheet)

        if UIImagePickerController.isSourceTypeAvailable(.camera) {
            sheet.addAction(UIAlertAction(title: "Take Photo", style: .default) { [weak self] _ in
                guard let self else { return }
                self.imagePickerHelper = ImagePickerHelper(presentationController: self)
                self.imagePickerHelper?.presentCameraPicker { [weak self] image in
                    guard let self else { return }
                    self.selectedProfileImage = image
                    self.profileImageView.tintColor = nil
                    if let croppedImage = ImagePickerHelper.cropToCircle(image: image) {
                        self.profileImageView.image = croppedImage
                    } else {
                        self.profileImageView.image = image
                    }
                }
            })
        }

        sheet.addAction(UIAlertAction(title: "Choose Photo", style: .default) { [weak self] _ in
            guard let self else { return }
            self.imagePickerHelper = ImagePickerHelper(presentationController: self)
            self.imagePickerHelper?.presentImagePicker { [weak self] image in
                guard let self else { return }
                self.selectedProfileImage = image
                self.profileImageView.tintColor = nil
                if let croppedImage = ImagePickerHelper.cropToCircle(image: image) {
                    self.profileImageView.image = croppedImage
                } else {
                    self.profileImageView.image = image
                }
            }
        })

        if selectedProfileImage != nil {
            sheet.addAction(UIAlertAction(title: "Remove Photo", style: .destructive) { [weak self] _ in
                self?.selectedProfileImage = nil
                self?.resetProfileImageToDefault()
            })
        }

        sheet.addAction(UIAlertAction(title: "Cancel", style: .cancel))

        if let popover = sheet.popoverPresentationController {
            popover.sourceView = sender
            popover.sourceRect = sender.bounds
        }

        present(sheet, animated: true)
    }

    @objc private func officialEmailDidChange() {
        let email = officialEmailTextField.text ?? ""
        guard !email.isEmpty else {
            setOfficialEmailError(nil)
            return
        }
        if email.contains("@") && email.contains(".") {
            setOfficialEmailError(nil)
        }
    }

    private func setOfficialEmailError(_ message: String?) {
        if let message {
            // Highlight the exact field with a red border.
            officialEmailTextField.layer.borderWidth = 1.0
            officialEmailTextField.layer.borderColor = UIColor.systemRed.cgColor

            // Insert/update inline error label below the field (inside the stack view).
            let stackView = officialEmailTextField.superview as? UIStackView
                ?? officialEmailTextField.superview?.superview as? UIStackView

            if let stackView {
                if officialEmailErrorLabel == nil {
                    let label = UILabel()
                    label.numberOfLines = 0
                    label.font = UIFont.systemFont(ofSize: 12)
                    label.textColor = .systemRed
                    officialEmailErrorLabel = label

                    let insertIndex = stackView.arrangedSubviews.firstIndex(of: officialEmailTextField).map { $0 + 1 } ?? stackView.arrangedSubviews.count
                    stackView.insertArrangedSubview(label, at: insertIndex)
                }
                officialEmailErrorLabel?.text = message
            } else {
                // Fallback: if we can't find the stack view, do nothing.
                // (Better than crashing.)
            }
        } else {
            officialEmailTextField.layer.borderWidth = 0
            officialEmailTextField.layer.borderColor = UIColor.clear.cgColor
            if let label = officialEmailErrorLabel {
                let stackView = officialEmailTextField.superview as? UIStackView
                    ?? officialEmailTextField.superview?.superview as? UIStackView
                stackView?.removeArrangedSubview(label)
                label.removeFromSuperview()
            }
            officialEmailErrorLabel = nil
        }
    }
    
    @IBAction func learnMoreButtonTapped(_ sender: UIButton) {
        // Show alert about verification process
        let alert = UIAlertController(
            title: "Domain Verification",
            message: "We'll send a verification code to your official email to confirm your organization's domain. This helps maintain trust in our platform.",
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
    
    @IBAction func continueButtonTapped(_ sender: UIButton) {
        view.endEditing(true)
        guard validateForm() else { return }

        let orgName      = organizationNameTextField.text ?? ""
        let contactEmail = officialEmailTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false ? officialEmailTextField.text! : (contactEmailTextField.text ?? "")
        var descriptionText: String? = descriptionTextView.text?.trimmingCharacters(in: .whitespacesAndNewlines)
        if descriptionText == descriptionPlaceholder { descriptionText = nil }
        let description  = descriptionText?.nilIfEmpty
        let website  = websiteTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
        let github   = githubTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
        let linkedin = linkedinTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
        let twitter  = twitterTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty

        continueButton.isEnabled = false

        Task {
            do {
                try await SupabaseManager.shared.saveOrganizerProfile(
                    organizationName: orgName,
                    contactEmail: contactEmail,
                    description: description,
                    website: website,
                    github: github,
                    linkedin: linkedin,
                    twitter: twitter
                )
                if let authId = await SupabaseManager.shared.currentAuthUserId(),
                   let email = await SupabaseManager.shared.currentUserInfo()?.email {
                    let (org, _) = try await SupabaseDataService.shared.syncOrganizer(authUserId: authId, email: email, organizationName: orgName, contactEmail: contactEmail, description: description, website: website, github: github, linkedin: linkedin, twitter: twitter)
                    await MainActor.run {
                        OrganizationDataModel.shared.setCurrentOrganization(org)
                        if let image = selectedProfileImage {
                            saveProfileImage(image, for: org.id)
                        }
                    }
                }
                await MainActor.run {
                    continueButton.isEnabled = true
                    navigateToOrganizerHome()
                }
            } catch {
                await MainActor.run {
                    continueButton.isEnabled = true
                    showAlert(title: "Error", message: error.localizedDescription)
                }
            }
        }
    }
    
    // MARK: - Helper Methods
    private func validateForm() -> Bool {
        // Check organization name
        guard let orgName = organizationNameTextField.text, !orgName.isEmpty else {
            showAlert(title: "Required Field", message: "Please enter your organization name.")
            return false
        }
        
        // Clear inline error before validation.
        setOfficialEmailError(nil)

        // Check official email (inline error)
        let email = officialEmailTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false ? officialEmailTextField.text! : (contactEmailTextField.text ?? "")
        guard !email.isEmpty else {
            setOfficialEmailError("Please enter your official/contact email.")
            return false
        }
        
        // Validate email format (inline error)
        guard email.contains("@") && email.contains(".") else {
            setOfficialEmailError("Please enter a valid official email address.")
            return false
        }
        
        return true
    }
    
    private func saveProfileImage(_ image: UIImage, for organizationId: UUID) {
        guard let imageData = image.jpegData(compressionQuality: 0.8) else { return }
        
        let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let fileName = "org_\(organizationId.uuidString).jpg"
        let filePath = documentsPath.appendingPathComponent(fileName)
        
        do {
            try imageData.write(to: filePath)
            print("✅ Profile image saved to: \(filePath.path)")
            
            // Update organization with logo path
            if var org = OrganizationDataModel.shared.getCurrentOrganization() {
                org.logo = fileName
                OrganizationDataModel.shared.updateOrganization(org)
            }
        } catch {
            print("❌ Error saving profile image: \(error)")
        }
    }
    
    private func navigateToOrganizerHome() {
        // Instantiate the organization tabs
        let storyboard = UIStoryboard(name: "Main", bundle: nil)
        if let tabBarController = storyboard.instantiateViewController(withIdentifier: "OrganizationTabs") as? UITabBarController {
            // Set as root view controller
            if let window = view.window {
                window.rootViewController = tabBarController
                window.makeKeyAndVisible()
                
                // Add transition animation
                UIView.transition(with: window, duration: 0.3, options: .transitionCrossDissolve, animations: nil)
            }
        }
    }
    
    private func showAlert(title: String, message: String) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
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
        
        scrollView.keyboardDismissMode = .interactive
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

// MARK: - UITextViewDelegate
extension OrganizerProfileSetupViewController: UITextViewDelegate {
    func textViewDidBeginEditing(_ textView: UITextView) {
        if textView.textColor == UIColor(white: 0.6, alpha: 0.8) && textView.text == descriptionPlaceholder {
            textView.text = ""
            textView.textColor = .white
        }
    }
    
    func textViewDidEndEditing(_ textView: UITextView) {
        if textView.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            setupDescriptionPlaceholder()
        }
    }
}

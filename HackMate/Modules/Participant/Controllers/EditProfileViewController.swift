//
//  EditProfileViewController.swift
//  HackMate
//
//  Created by Manik Lakhanpal on 20/11/25.
//

import UIKit
import PhotosUI

class EditProfileViewController: UIViewController {
    
    // MARK: - Outlets
    @IBOutlet weak var scrollView: UIScrollView!
    @IBOutlet weak var profileImageView: UIImageView!
    @IBOutlet weak var editImageButton: UIButton!
    @IBOutlet weak var fullNameTextField: UITextField!
    @IBOutlet weak var usernameTextField: UITextField!
    @IBOutlet weak var bioTextView: UITextView!
    @IBOutlet weak var skillsTextField: UITextField!
    @IBOutlet weak var skillsCollectionView: UICollectionView!
    @IBOutlet weak var githubTextField: UITextField!
    @IBOutlet weak var linkedinTextField: UITextField!
    @IBOutlet weak var twitterTextField: UITextField?
    @IBOutlet weak var websiteTextField: UITextField!
    
    // MARK: - Properties
    private var currentUser: User?
    private var selectedSkills: Set<String> = []
    private var imagePickerHelper: ImagePickerHelper?
    private var hasUnsavedChanges = false
    private var originalUsername: String = ""
    
    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        setupNavigationBar()
        setupUI()
        setupCollectionView()
        setupKeyboardHandling()
        setupTextFieldDelegates()
        loadUserData()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        profileImageView.layer.cornerRadius = profileImageView.bounds.width / 2
    }
    
    // MARK: - Navigation Bar Setup
    private func setupNavigationBar() {
        title = "Edit Profile"
        navigationController?.navigationBar.prefersLargeTitles = true
        navigationController?.navigationBar.largeTitleTextAttributes = [.foregroundColor: UIColor.white]
        navigationController?.navigationBar.tintColor = .white
        
        // Add Done button to right
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            barButtonSystemItem: .done,
            target: self,
            action: #selector(saveButtonTapped)
        )
    }
    
    // MARK: - Setup
    private func setupUI() {
        scrollView.keyboardDismissMode = .interactive
        
        // Profile image
        profileImageView.clipsToBounds = true
        profileImageView.contentMode = .scaleAspectFill
        profileImageView.backgroundColor = UIColor(white: 0.2, alpha: 1.0)
        
        // Edit button - make circular
        editImageButton.layer.cornerRadius = 17.5
        editImageButton.clipsToBounds = true
        editImageButton.tintColor = .black
        
        // Text fields
        styleTextField(fullNameTextField)
        styleTextField(usernameTextField)
        styleTextField(skillsTextField)
        styleTextField(githubTextField)
        styleTextField(linkedinTextField)
        twitterTextField.map { styleTextField($0) }
        styleTextField(websiteTextField)
        
        // Bio text view
        styleTextView(bioTextView)
        
        // Skills text field delegate
        skillsTextField.delegate = self
    }
    
    private func setupCollectionView() {
        skillsCollectionView.delegate = self
        skillsCollectionView.dataSource = self
        skillsCollectionView.register(SkillTagCell.self, forCellWithReuseIdentifier: "SkillTagCell")
        
        let layout = UICollectionViewFlowLayout()
        layout.scrollDirection = .horizontal
        layout.minimumInteritemSpacing = 8
        layout.minimumLineSpacing = 8
        layout.estimatedItemSize = UICollectionViewFlowLayout.automaticSize
        skillsCollectionView.collectionViewLayout = layout
        skillsCollectionView.backgroundColor = .clear
        skillsCollectionView.showsHorizontalScrollIndicator = false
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
    
    private func setupTextFieldDelegates() {
        fullNameTextField.addTarget(self, action: #selector(textFieldDidChange), for: .editingChanged)
        usernameTextField.addTarget(self, action: #selector(textFieldDidChange), for: .editingChanged)
        githubTextField.addTarget(self, action: #selector(textFieldDidChange), for: .editingChanged)
        linkedinTextField.addTarget(self, action: #selector(textFieldDidChange), for: .editingChanged)
        twitterTextField?.addTarget(self, action: #selector(textFieldDidChange), for: .editingChanged)
        websiteTextField.addTarget(self, action: #selector(textFieldDidChange), for: .editingChanged)
        bioTextView.delegate = self
    }
    
    private func styleTextField(_ textField: UITextField) {
        textField.layer.cornerRadius = 12
        textField.clipsToBounds = true
        textField.textColor = .white
        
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
    
    private func styleTextView(_ textView: UITextView) {
        textView.layer.cornerRadius = 12
        textView.clipsToBounds = true
        textView.textColor = .white
        textView.font = UIFont.systemFont(ofSize: 15)
        textView.textContainerInset = UIEdgeInsets(top: 12, left: 12, bottom: 12, right: 12)
        textView.backgroundColor = UIColor(red: 0.118, green: 0.125, blue: 0.216, alpha: 1.0)
    }
    
    // MARK: - Load Data
    private func loadUserData() {
        guard let user = UserDataModel.shared.getCurrentUser() else {
            showAlert(title: "Error", message: "Unable to load user data")
            return
        }
        
        currentUser = user
        originalUsername = user.username
        
        // Populate fields
        fullNameTextField.text = user.fullName
        usernameTextField.text = user.username
        bioTextView.text = user.bio
        githubTextField.text = user.github
        linkedinTextField.text = user.linkedIn
        twitterTextField?.text = user.twitter
        websiteTextField.text = user.website
        
        // Load skills
        if let skills = user.skills {
            selectedSkills = Set(skills)
        }
        
        // Set default profile image
        if let defaultImage = UIImage(systemName: "person.circle.fill") {
            profileImageView.image = defaultImage
            profileImageView.tintColor = UIColor(white: 0.5, alpha: 1.0)
        }
        
        skillsCollectionView.reloadData()
    }
    
    // MARK: - Actions
    @objc private func saveButtonTapped() {
        AuthGate.requireAuth(from: self) { [weak self] in
            guard let self = self else { return }
            self.view.endEditing(true)
            
            // Validate required fields
            guard let fullName = self.fullNameTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines),
                  !fullName.isEmpty else {
                self.showAlert(title: "Error", message: "Please enter your full name")
                return
            }
            
            guard let username = self.usernameTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines),
                  !username.isEmpty else {
                self.showAlert(title: "Error", message: "Please enter a username")
                return
            }
            
            // Check username uniqueness (if changed)
            if username != self.originalUsername && UserDataModel.shared.userExists(username: username) {
                self.showAlert(title: "Error", message: "Username already taken. Please choose another one.")
                return
            }
            
            // Get optional fields
            let bio = self.bioTextView.text?.trimmingCharacters(in: .whitespacesAndNewlines)
            let github = self.githubTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines)
            let linkedin = self.linkedinTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines)
            let twitter = self.twitterTextField?.text?.trimmingCharacters(in: .whitespacesAndNewlines)
            let website = self.websiteTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines)
            
            // Validate URLs if provided
            if let github = github, !github.isEmpty, !self.isValidURL(github) {
                self.showAlert(title: "Error", message: "Please enter a valid GitHub URL")
                return
            }
            
            if let linkedin = linkedin, !linkedin.isEmpty, !self.isValidURL(linkedin) {
                self.showAlert(title: "Error", message: "Please enter a valid LinkedIn URL")
                return
            }
            
            if let twitter = twitter, !twitter.isEmpty, !self.isValidURL(twitter) {
                self.showAlert(title: "Error", message: "Please enter a valid Twitter URL")
                return
            }
            
            if let website = website, !website.isEmpty, !self.isValidURL(website) {
                self.showAlert(title: "Error", message: "Please enter a valid Website URL")
                return
            }
            
            // Update user
            guard var updatedUser = self.currentUser else { return }
            
            updatedUser.fullName = fullName
            updatedUser.username = username
            updatedUser.bio = bio?.isEmpty == false ? bio : nil
            updatedUser.skills = Array(self.selectedSkills)
            updatedUser.github = github?.isEmpty == false ? github : nil
            updatedUser.linkedIn = linkedin?.isEmpty == false ? linkedin : nil
            updatedUser.twitter = twitter?.isEmpty == false ? twitter : nil
            updatedUser.website = website?.isEmpty == false ? website : nil
            
            Task {
                do {
                    try await UserDataModel.shared.updateUserInSupabase(updatedUser)
                    try await SupabaseManager.shared.saveParticipantProfile(fullName: fullName, username: username, bio: updatedUser.bio, skills: updatedUser.skills ?? [], github: updatedUser.github, linkedin: updatedUser.linkedIn, twitter: updatedUser.twitter)
                    await MainActor.run {
                        let alert = UIAlertController(title: "Success", message: "Profile updated successfully!", preferredStyle: .alert)
                        alert.addAction(UIAlertAction(title: "OK", style: .default) { [weak self] _ in
                            self?.hasUnsavedChanges = false
                            self?.navigationController?.popViewController(animated: true)
                        })
                        self.present(alert, animated: true)
                    }
                } catch {
                    await MainActor.run {
                        self.showAlert(title: "Error", message: error.localizedDescription)
                    }
                }
            }
        }
    }
    
    @IBAction func editImageButtonTapped(_ sender: UIButton) {
        imagePickerHelper = ImagePickerHelper(presentationController: self)
        imagePickerHelper?.presentImagePicker { [weak self] image in
            if let croppedImage = ImagePickerHelper.cropToCircle(image: image) {
                self?.profileImageView.image = croppedImage
                self?.hasUnsavedChanges = true
            }
        }
    }
    
    // MARK: - Validation
    private func isValidURL(_ urlString: String) -> Bool {
        guard let url = URL(string: urlString) else { return false }
        return url.scheme == "http" || url.scheme == "https"
    }
    
    // MARK: - Alert Helper
    private func showAlert(title: String, message: String) {
        let alert = UIAlertController(
            title: title,
            message: message,
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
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
    
    @objc private func textFieldDidChange() {
        hasUnsavedChanges = true
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
    }
}

// MARK: - UITextFieldDelegate
extension EditProfileViewController: UITextFieldDelegate {
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        if textField == skillsTextField {
            // Add skill when return is pressed
            if let skill = textField.text?.trimmingCharacters(in: .whitespacesAndNewlines),
               !skill.isEmpty {
                selectedSkills.insert(skill)
                skillsCollectionView.reloadData()
                textField.text = ""
                hasUnsavedChanges = true
            }
            return false
        }
        
        textField.resignFirstResponder()
        return true
    }
}

// MARK: - UITextViewDelegate
extension EditProfileViewController: UITextViewDelegate {
    func textViewDidChange(_ textView: UITextView) {
        hasUnsavedChanges = true
    }
}

// MARK: - UICollectionViewDelegate, UICollectionViewDataSource
extension EditProfileViewController: UICollectionViewDelegate, UICollectionViewDataSource {
    
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return selectedSkills.count
    }
    
    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        guard let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "SkillTagCell", for: indexPath) as? SkillTagCell else {
            return UICollectionViewCell()
        }
        
        let skill = Array(selectedSkills)[indexPath.item]
        cell.configure(with: skill, isSelected: true)
        
        return cell
    }
    
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        // Remove skill on tap
        let skill = Array(selectedSkills)[indexPath.item]
        selectedSkills.remove(skill)
        collectionView.reloadData()
        hasUnsavedChanges = true
    }
}
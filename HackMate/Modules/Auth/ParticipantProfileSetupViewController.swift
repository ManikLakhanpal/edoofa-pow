//
//  ParticipantProfileViewController.swift
//  HackMate
//
//  Created by Manik Lakhanpal on 18/11/25.
//

import UIKit
import PhotosUI

class ParticipantProfileSetupViewController: UIViewController {
    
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
    @IBOutlet weak var twitterTextField: UITextField!
    @IBOutlet weak var continueButton: UIButton!
    
    // MARK: - Properties
    private var selectedSkills: Set<String> = []
    private let predefinedSkills = ["React", "Python", "UI/UX Design", "DevOps", "Swift", "Node.js", "Figma", "Flutter"]
    private var imagePickerHelper: ImagePickerHelper?
    private let bioPlaceholder = "Tell us about yourself"
    
    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupCollectionView()
        setupKeyboardHandling()
    }
    
    // MARK: - Setup
    private func setupUI() {
        // Navigation
        navigationController?.navigationBar.largeTitleTextAttributes = [.foregroundColor: UIColor.white]
        
        scrollView.keyboardDismissMode = .interactive
        
        // Profile image
        profileImageView.layer.cornerRadius = 80  // 160/2
        profileImageView.clipsToBounds = true
        profileImageView.contentMode = .scaleAspectFit  // Changed from scaleAspectFill
        profileImageView.backgroundColor = UIColor(white: 0.2, alpha: 1.0)  // Explicitly set background

        // Edit button - make circular
        editImageButton.layer.cornerRadius = 17.5  // 35/2
        editImageButton.clipsToBounds = true
        editImageButton.tintColor = .black

        // Set default profile icon
        if let defaultImage = UIImage(systemName: "person.circle.fill") {
            profileImageView.image = defaultImage
            profileImageView.tintColor = UIColor(white: 0.5, alpha: 1.0)  // Lighter tint so it's more visible
        }
        
        // Text fields
        styleTextField(fullNameTextField)
        styleTextField(usernameTextField)
        styleTextField(skillsTextField)
        styleTextField(githubTextField)
        styleTextField(linkedinTextField)
        styleTextField(twitterTextField)
        
        // Bio text view
        bioTextView.delegate = self
        styleTextView(bioTextView)
        setupBioPlaceholder()
        
        // Continue button
        continueButton.layer.cornerRadius = 12
        continueButton.clipsToBounds = true
    }
    
    private func setupBioPlaceholder() {
        bioTextView.text = bioPlaceholder
        bioTextView.textColor = UIColor(white: 0.6, alpha: 0.8)
    }
    
    private func setupCollectionView() {
        skillsCollectionView.delegate = self
        skillsCollectionView.dataSource = self
        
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
    
    private func styleTextField(_ textField: UITextField) {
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
        textView.layer.borderWidth = 1.0
        textView.layer.borderColor = UIColor(white: 0.3, alpha: 0.5).cgColor
        textView.layer.cornerRadius = 12
        textView.clipsToBounds = true
        textView.textColor = .white
        textView.font = UIFont.systemFont(ofSize: 15)
        textView.textContainerInset = UIEdgeInsets(top: 12, left: 12, bottom: 12, right: 12)
    }
    
    // MARK: - Actions
    @IBAction func editImageButtonTapped(_ sender: UIButton) {
        imagePickerHelper = ImagePickerHelper(presentationController: self)
        imagePickerHelper?.presentImagePicker { [weak self] image in
            if let croppedImage = ImagePickerHelper.cropToCircle(image: image) {
                self?.profileImageView.image = croppedImage
            }
        }
    }
    
    @IBAction func continueButtonTapped(_ sender: UIButton) {
        view.endEditing(true)

        guard
            let fullName = fullNameTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines), !fullName.isEmpty,
            let username = usernameTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines), !username.isEmpty
        else {
            showAlert(title: "Error", message: "Please enter your full name and username")
            return
        }

        var bio = bioTextView.text?.trimmingCharacters(in: .whitespacesAndNewlines)
        if bio == bioPlaceholder { bio = nil }
        let skills   = Array(selectedSkills)
        let github   = githubTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
        let linkedin = linkedinTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
        let twitter  = twitterTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty

        continueButton.isEnabled = false

        Task {
            do {
                try await SupabaseManager.shared.saveParticipantProfile(
                    fullName: fullName,
                    username: username,
                    bio: bio?.nilIfEmpty,
                    skills: skills,
                    github: github,
                    linkedin: linkedin,
                    twitter: twitter
                )
                if let authId = await SupabaseManager.shared.currentAuthUserId(),
                   let email = await SupabaseManager.shared.currentUserInfo()?.email {
                    let (user, _) = try await SupabaseDataService.shared.syncParticipant(authUserId: authId, email: email, fullName: fullName, username: username, bio: bio, skills: skills, github: github, linkedin: linkedin, twitter: twitter)
                    await MainActor.run {
                        UserDataModel.shared.setCurrentUser(user)
                    }
                }
                await MainActor.run {
                    continueButton.isEnabled = true
                    SignUpViewController.tempSignupEmail = nil
                    SessionState.shared.markAuthenticated(role: "participant")
                    GuestSessionManager.shared.setGuest(false)
                    navigateToUserTabs()
                }
            } catch {
                await MainActor.run {
                    continueButton.isEnabled = true
                    showAlert(title: "Error", message: error.localizedDescription)
                }
            }
        }
    }
    
    // MARK: - Navigation
    
    private func navigateToUserTabs() {
        let storyboard = UIStoryboard(name: "Main", bundle: nil)
        if let tabBarController = storyboard.instantiateViewController(withIdentifier: "UserTabs") as? UITabBarController {
            tabBarController.modalPresentationStyle = .fullScreen
            
            // Present from the navigation controller's view controller if available
            if let navigationController = self.navigationController {
                navigationController.present(tabBarController, animated: true, completion: nil)
            } else {
                present(tabBarController, animated: true, completion: nil)
            }
        } else {
            print("⚠️ Error: Could not instantiate User Tabs")
            showAlert(title: "Error", message: "Unable to navigate. Please try again.")
        }
    }
    
    // MARK: - Alert Helper
    
    private func showAlert(title: String, message: String) {
        let alert = UIAlertController(
            title: title,
            message: message,
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true, completion: nil)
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

// MARK: - UICollectionViewDelegate, UICollectionViewDataSource
extension ParticipantProfileSetupViewController: UICollectionViewDelegate, UICollectionViewDataSource {
    
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return predefinedSkills.count
    }
    
    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        guard let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "SkillTagCell", for: indexPath) as? SkillTagCell else {
            return UICollectionViewCell()
        }
        
        let skill = predefinedSkills[indexPath.item]
        let isSelected = selectedSkills.contains(skill)
        cell.configure(with: skill, isSelected: isSelected)
        
        return cell
    }
    
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        let skill = predefinedSkills[indexPath.item]
        
        if selectedSkills.contains(skill) {
            selectedSkills.remove(skill)
        } else {
            selectedSkills.insert(skill)
        }
        
        collectionView.reloadItems(at: [indexPath])
    }
}

// MARK: - UITextViewDelegate
extension ParticipantProfileSetupViewController: UITextViewDelegate {
    func textViewDidBeginEditing(_ textView: UITextView) {
        if textView.textColor == UIColor(white: 0.6, alpha: 0.8) && textView.text == bioPlaceholder {
            textView.text = ""
            textView.textColor = .white
        }
    }
    
    func textViewDidEndEditing(_ textView: UITextView) {
        if textView.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            textView.text = bioPlaceholder
            textView.textColor = UIColor(white: 0.6, alpha: 0.8)
        }
    }
}


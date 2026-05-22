//
//  CreateTeamViewController.swift
//  HackMate
//
//  Created by Manik Lakhanpal on 16/12/25.
//

import UIKit
import PhotosUI

class CreateTeamViewController: UIViewController {
    
    // MARK: - IBOutlets
    @IBOutlet weak var scrollView: UIScrollView!
    @IBOutlet weak var teamImageView: UIView! // Changed to UIView (container)
    @IBOutlet weak var editImageButton: UIButton!
    @IBOutlet weak var teamNameTextField: UITextField!
    @IBOutlet weak var nameCharCountLabel: UILabel!
    @IBOutlet weak var descriptionTextView: UITextView!
    @IBOutlet weak var descCharCountLabel: UILabel!
    @IBOutlet weak var createTeamButton: UIButton!
    
    // MARK: - Properties
    private var imagePickerHelper: ImagePickerHelper?
    private var selectedImage: UIImage?
    
    // Hackathon for this team (set when navigating)
    var hackathon: Hackathon?
    
    private let maxNameLength = 50
    private let maxDescLength = 500
    
    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupKeyboardHandling()
        setupImagePicker()
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
    }
    
    // MARK: - Setup Methods
    private func setupUI() {
        // Set navigation bar styling
        navigationController?.navigationBar.tintColor = .white
        title = "Create a Team"
        
        // Setup text field
        teamNameTextField.delegate = self
        teamNameTextField.addTarget(self, action: #selector(textFieldDidChange), for: .editingChanged)
        teamNameTextField.attributedPlaceholder = NSAttributedString(
            string: "Enter Team Name",
            attributes: [NSAttributedString.Key.foregroundColor: UIColor(white: 0.6, alpha: 0.8)]
        )
        
        // Add padding to text field
        let paddingView = UIView(frame: CGRect(x: 0, y: 0, width: 16, height: 50))
        teamNameTextField.leftView = paddingView
        teamNameTextField.leftViewMode = .always
        let rightPaddingView = UIView(frame: CGRect(x: 0, y: 0, width: 16, height: 50))
        teamNameTextField.rightView = rightPaddingView
        teamNameTextField.rightViewMode = .always
        
        // Setup text view
        descriptionTextView.delegate = self
        descriptionTextView.textContainerInset = UIEdgeInsets(top: 12, left: 12, bottom: 12, right: 12)
        descriptionTextView.text = "Add Description"
        descriptionTextView.textColor = UIColor(white: 0.6, alpha: 0.8)
        
        // Setup character count labels
        nameCharCountLabel.text = "0/\(maxNameLength)"
        descCharCountLabel.text = "0/\(maxDescLength)"
        
        // Add tap gesture to dismiss keyboard
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(dismissKeyboard))
        tapGesture.cancelsTouchesInView = false
        view.addGestureRecognizer(tapGesture)
        
        // teamImageView is now a UIView container, not UIImageView
        // No need to set default image as placeholder is in storyboard
    }
    
    private func setupImagePicker() {
        imagePickerHelper = ImagePickerHelper(presentationController: self)
        
        // Add tap gesture to image view container
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(handleImageTap))
        teamImageView.addGestureRecognizer(tapGesture)
        teamImageView.isUserInteractionEnabled = true
        
        // Connect edit button action
        editImageButton.addTarget(self, action: #selector(handleImageTap), for: .touchUpInside)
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
    }
    
    // MARK: - Actions
    @objc private func handleImageTap() {
        imagePickerHelper?.presentImagePicker { [weak self] image in
            guard let self = self else { return }
            self.selectedImage = image
            
            // Update the container view to show the selected image
            // Remove placeholder elements and add image view
            self.teamImageView.subviews.forEach { $0.removeFromSuperview() }
            
            let imageView = UIImageView(frame: self.teamImageView.bounds)
            imageView.image = image
            imageView.contentMode = .scaleAspectFill
            imageView.clipsToBounds = true
            imageView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
            self.teamImageView.addSubview(imageView)
        }
    }
    
    @IBAction func createTeamTapped(_ sender: UIButton) {
        dismissKeyboard()
        
        // Validate team name
        guard let teamName = teamNameTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines),
              !teamName.isEmpty else {
            showAlert(title: "Error", message: "Please enter a team name")
            return
        }
        
        guard teamName.count <= maxNameLength else {
            showAlert(title: "Error", message: "Team name must be \(maxNameLength) characters or less")
            return
        }
        
        // Get description (optional)
        var teamDescription: String? = nil
        if let descText = descriptionTextView.text,
           descText != "Add Description",
           !descText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            let trimmedDesc = descText.trimmingCharacters(in: .whitespacesAndNewlines)
            
            guard trimmedDesc.count <= maxDescLength else {
                showAlert(title: "Error", message: "Description must be \(maxDescLength) characters or less")
                return
            }
            
            teamDescription = trimmedDesc
        }
        
        // Data will be passed via segue - performSegue is triggered by storyboard button connection
        // No need to call createTeam here as we're navigating to Team Phoenix screen
    }
    
    // MARK: - Team Creation
    private func createTeam(name: String, description: String?) {
        guard let hackathon = hackathon,
              let currentUser = UserDataModel.shared.getCurrentUser() else {
            showAlert(title: "Error", message: "Unable to create team. Please try again.")
            return
        }
        
        // Create the team object
        let team = Team(
            name: name,
            hackathonId: hackathon.id,
            leaderId: currentUser.id,
            memberIds: [currentUser.id],
            description: description,
            teamMembers: nil
        )
        
        Task {
            do {
                try await TeamDataModel.shared.addTeamInSupabase(team)
                let leaderMember = TeamMemberDataModel.shared.createTeamMember(teamId: team.id, userId: currentUser.id, role: .leader)
                try await SupabaseDataService.shared.insertTeamMember(leaderMember)
                await MainActor.run {
                    let alert = UIAlertController(title: "Success", message: "Team '\(name)' created successfully!", preferredStyle: .alert)
                    alert.addAction(UIAlertAction(title: "OK", style: .default) { [weak self] _ in
                        self?.clearForm()
                        self?.navigationController?.popViewController(animated: true)
                    })
                    present(alert, animated: true)
                }
            } catch {
                await MainActor.run {
                    showAlert(title: "Error", message: error.localizedDescription)
                }
            }
        }
    }
    
    private func clearForm() {
        teamNameTextField.text = ""
        descriptionTextView.text = "Add Description"
        descriptionTextView.textColor = UIColor(white: 0.6, alpha: 0.8)
        selectedImage = nil
        
        // Restore placeholder in container
        teamImageView.subviews.forEach { $0.removeFromSuperview() }
        
        // Re-add camera icon
        let iconConfig = UIImage.SymbolConfiguration(pointSize: 40, weight: .medium, scale: .large)
        let cameraIcon = UIImageView(image: UIImage(systemName: "camera.fill", withConfiguration: iconConfig))
        cameraIcon.tintColor = UIColor(red: 0.357, green: 0.388, blue: 0.918, alpha: 0.5)
        cameraIcon.translatesAutoresizingMaskIntoConstraints = false
        teamImageView.addSubview(cameraIcon)
        
        let hintLabel = UILabel()
        hintLabel.text = "Tap to add team image"
        hintLabel.font = UIFont.systemFont(ofSize: 14)
        hintLabel.textColor = UIColor(red: 0.357, green: 0.388, blue: 0.918, alpha: 0.7)
        hintLabel.translatesAutoresizingMaskIntoConstraints = false
        teamImageView.addSubview(hintLabel)
        
        NSLayoutConstraint.activate([
            cameraIcon.centerXAnchor.constraint(equalTo: teamImageView.centerXAnchor),
            cameraIcon.centerYAnchor.constraint(equalTo: teamImageView.centerYAnchor, constant: -10),
            cameraIcon.widthAnchor.constraint(equalToConstant: 60),
            cameraIcon.heightAnchor.constraint(equalToConstant: 50),
            
            hintLabel.centerXAnchor.constraint(equalTo: teamImageView.centerXAnchor),
            hintLabel.topAnchor.constraint(equalTo: cameraIcon.bottomAnchor, constant: 10)
        ])
        
        nameCharCountLabel.text = "0/\(maxNameLength)"
        descCharCountLabel.text = "0/\(maxDescLength)"
    }
    
    // MARK: - Helper Methods
    @objc private func textFieldDidChange() {
        let count = teamNameTextField.text?.count ?? 0
        nameCharCountLabel.text = "\(count)/\(maxNameLength)"
        
        // Change color to red when approaching limit
        if count >= maxNameLength * 9 / 10 { // 90% capacity
            nameCharCountLabel.textColor = UIColor(red: 1.0, green: 0.3, blue: 0.3, alpha: 1.0)
        } else {
            nameCharCountLabel.textColor = UIColor(red: 0.6, green: 0.6, blue: 0.6, alpha: 1.0)
        }
        
        // Enforce character limit
        if count > maxNameLength {
            teamNameTextField.text = String(teamNameTextField.text?.prefix(maxNameLength) ?? "")
        }
    }
    
    private func updateDescriptionCharCount() {
        let text = descriptionTextView.text ?? ""
        let count = text == "Add Description" ? 0 : text.count
        descCharCountLabel.text = "\(count)/\(maxDescLength)"
        
        // Change color to red when approaching limit
        if count >= maxDescLength * 9 / 10 { // 90% capacity
            descCharCountLabel.textColor = UIColor(red: 1.0, green: 0.3, blue: 0.3, alpha: 1.0)
        } else {
            descCharCountLabel.textColor = UIColor(red: 0.6, green: 0.6, blue: 0.6, alpha: 1.0)
        }
    }
    
    @objc private func dismissKeyboard() {
        view.endEditing(true)
    }
    
    @objc private func keyboardWillShow(notification: NSNotification) {
        guard let keyboardFrame = notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else {
            return
        }
        
        let keyboardHeight = keyboardFrame.height
        scrollView.contentInset = UIEdgeInsets(top: 0, left: 0, bottom: keyboardHeight, right: 0)
        scrollView.scrollIndicatorInsets = scrollView.contentInset
    }
    
    @objc private func keyboardWillHide(notification: NSNotification) {
        scrollView.contentInset = .zero
        scrollView.scrollIndicatorInsets = .zero
    }
    
    private func showAlert(title: String, message: String) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
    
    // MARK: - Navigation
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if segue.identifier == "createTeamSegue" {
            if let teamVC = segue.destination as? TeamViewController {
                guard let hackathon = hackathon,
                      let currentUser = UserDataModel.shared.getCurrentUser() else {
                    return
                }
                
                // Pass team data to Team Phoenix screen
                let teamName = teamNameTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                
                var teamDescription: String? = nil
                if let descText = descriptionTextView.text,
                   descText != "Add Description",
                   !descText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    teamDescription = descText.trimmingCharacters(in: .whitespacesAndNewlines)
                }
                
                // Create team object with the entered data
                let team = Team(
                    name: teamName,
                    hackathonId: hackathon.id,
                    leaderId: currentUser.id,
                    memberIds: [currentUser.id],
                    description: teamDescription,
                    teamMembers: nil
                )
                
                // Pass the team object
                teamVC.team = team
                
                // Pass the selected image if available
                teamVC.teamImage = selectedImage
            }
        }
    }
}

// MARK: - UITextFieldDelegate
extension CreateTeamViewController: UITextFieldDelegate {
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        if textField == teamNameTextField {
            descriptionTextView.becomeFirstResponder()
        }
        return true
    }
}

// MARK: - UITextViewDelegate
extension CreateTeamViewController: UITextViewDelegate {
    func textViewDidBeginEditing(_ textView: UITextView) {
        if textView.text == "Add Description" {
            textView.text = ""
            textView.textColor = .white
        }
    }
    
    func textViewDidEndEditing(_ textView: UITextView) {
        if textView.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            textView.text = "Add Description"
            textView.textColor = UIColor(white: 0.6, alpha: 0.8)
        }
    }
    
    func textViewDidChange(_ textView: UITextView) {
        updateDescriptionCharCount()
    }
    
    func textView(_ textView: UITextView, shouldChangeTextIn range: NSRange, replacementText text: String) -> Bool {
        let currentText = textView.text ?? ""
        guard let stringRange = Range(range, in: currentText) else { return false }
        let updatedText = currentText.replacingCharacters(in: stringRange, with: text)
        
        // Enforce character limit
        return updatedText.count <= maxDescLength
    }
}

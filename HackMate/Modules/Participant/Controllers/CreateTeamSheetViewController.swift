//
//  CreateTeamSheetViewController.swift
//  HackMate
//
//  Created by Manik Lakhanpal on 16/12/25.
//

import UIKit

// MARK: - Delegate Protocol
protocol CreateTeamSheetDelegate: AnyObject {
    func didCreateTeam(_ team: Team)
}

class CreateTeamSheetViewController: UIViewController {
    
    // MARK: - Properties
    weak var delegate: CreateTeamSheetDelegate?
    /// When set, this hackathon is auto-selected and the dropdown is locked.
    var preselectedHackathonId: UUID?
    
    private var availableHackathons: [Hackathon] = []
    private var selectedHackathon: Hackathon?
    private var selectedTeamImage: UIImage?
    private var imagePickerHelper: ImagePickerHelper?
    
    // MARK: - IBOutlets
    @IBOutlet weak var teamLogoLabel: UILabel!
    @IBOutlet weak var teamLogoImageView: UIImageView!
    @IBOutlet weak var uploadLogoButton: UIButton!
    @IBOutlet weak var hackathonLabel: UILabel!
    @IBOutlet weak var hackathonDropdownButton: UIButton!
    @IBOutlet weak var teamNameLabel: UILabel!
    @IBOutlet weak var teamNameTextField: UITextField!
    @IBOutlet weak var charCountLabel: UILabel!
    @IBOutlet weak var descriptionLabel: UILabel!
    @IBOutlet weak var descriptionTextView: UITextView!
    @IBOutlet weak var descCharCountLabel: UILabel!
    @IBOutlet weak var createButton: UIButton!
    
    private let maxNameLength = 50
    private let maxDescLength = 500

    // Intentionally no keyboard-avoidance behavior for this sheet.
    
    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        configureNavigationBar()
        setupTextFieldPadding()
        setupTextViewInsets()
        setupImagePickerHelper()
        setupDefaultTeamLogo()
        setupHackathonDropdown()
        loadHackathons()
        setupDelegates()
        setupActions()
    }

    deinit {
    }

    private func configureNavigationBar() {
        // This controller is presented in a sheet navigation controller. Large titles
        // create a lot of empty space above the scroll view content.
        navigationController?.navigationBar.prefersLargeTitles = false
        navigationItem.largeTitleDisplayMode = .never
    }
    
    // MARK: - Setup
    private func setupTextFieldPadding() {
        // Add padding to text field
        teamNameTextField.leftView = UIView(frame: CGRect(x: 0, y: 0, width: 16, height: 50))
        teamNameTextField.leftViewMode = .always
        teamNameTextField.rightView = UIView(frame: CGRect(x: 0, y: 0, width: 16, height: 50))
        teamNameTextField.rightViewMode = .always
        
        // Set attributed placeholder
        teamNameTextField.attributedPlaceholder = NSAttributedString(
            string: "Enter team name",
            attributes: [.foregroundColor: UIColor(white: 0.6, alpha: 0.8)]
        )
    }
    
    private func setupTextViewInsets() {
        // Set text container insets
        descriptionTextView.textContainerInset = UIEdgeInsets(top: 12, left: 12, bottom: 12, right: 12)
    }
    
    private func setupImagePickerHelper() {
        imagePickerHelper = ImagePickerHelper(presentationController: self)
    }
    
    private func setupDefaultTeamLogo() {
        // Set default team icon with person.3 symbol
        let config = UIImage.SymbolConfiguration(pointSize: 40, weight: .medium)
        teamLogoImageView.image = UIImage(systemName: "person.3", withConfiguration: config)
        teamLogoImageView.tintColor = UIColor(white: 0.5, alpha: 1.0)
        teamLogoImageView.contentMode = .center
    }
    
    private func setupHackathonDropdown() {
        updateHackathonButton()
    }
    
    private func updateHackathonButton() {
        var actions: [UIAction] = []
        
        // Add "None" option
        let noneAction = UIAction(title: "None", state: selectedHackathon == nil ? .on : .off) { [weak self] _ in
            self?.selectedHackathon = nil
            self?.updateHackathonButton()
        }
        actions.append(noneAction)
        
        // Add all available hackathons
        for hackathon in availableHackathons {
            let isSelected = selectedHackathon?.id == hackathon.id
            let action = UIAction(title: hackathon.name, state: isSelected ? .on : .off) { [weak self] _ in
                self?.selectedHackathon = hackathon
                self?.updateHackathonButton()
            }
            actions.append(action)
        }
        
        let menu = UIMenu(title: "", children: actions)
        hackathonDropdownButton.menu = menu
        hackathonDropdownButton.showsMenuAsPrimaryAction = true
        
        // Update button title and add chevron icon
        let title = selectedHackathon?.name ?? "None"
        var config = UIButton.Configuration.plain()
        config.title = title
        config.baseForegroundColor = .white
        config.image = UIImage(systemName: "chevron.down")
        config.imagePlacement = .trailing
        config.imagePadding = 8
        config.titleAlignment = .leading
        config.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: 16, bottom: 0, trailing: 16)
        hackathonDropdownButton.configuration = config
        
        hackathonDropdownButton.contentHorizontalAlignment = .fill
    }
    
    private func setupDelegates() {
        teamNameTextField.delegate = self
        descriptionTextView.delegate = self
    }
    
    private func setupActions() {
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(dismissKeyboard))
        tapGesture.cancelsTouchesInView = false
        view.addGestureRecognizer(tapGesture)
    }

    // MARK: - Keyboard avoidance
    // Removed on purpose: user requested no layout shifting when focusing Description.
    
    private func loadHackathons() {
        Task {
            // Always fetch fresh data so the dropdown is never empty on a cold start
            try? await HackathonDataModel.shared.fetchHackathonsFromSupabase()
            try? await TeamDataModel.shared.fetchTeamsFromSupabase()
            
            await MainActor.run {
                var allHackathons = HackathonDataModel.shared.getAllHackathons()
                
                // Filter to only upcoming/ongoing hackathons
                let now = Date()
                allHackathons = allHackathons.filter { $0.dates.end >= now }
                
                // Get current user and filter out hackathons where user already has a team
                if let currentUser = UserDataModel.shared.getCurrentUser() {
                    let userTeams = TeamDataModel.shared.getTeams(forUser: currentUser.id)
                    let hackathonsWithTeams = Set(userTeams.compactMap { $0.hackathonId })
                    availableHackathons = allHackathons.filter { !hackathonsWithTeams.contains($0.id) }
                } else {
                    availableHackathons = allHackathons
                }
                
                // Sort by start date
                availableHackathons.sort { $0.dates.start < $1.dates.start }
                
                // Auto-select and lock the dropdown when a hackathon context was provided
                if let preselectedId = self.preselectedHackathonId,
                   let match = availableHackathons.first(where: { $0.id == preselectedId }) {
                    selectedHackathon = match
                    hackathonDropdownButton.isEnabled = false
                    hackathonDropdownButton.alpha = 0.6
                } else {
                    // Default to None (no context, or user already has a team for the preselected hackathon)
                    selectedHackathon = nil
                    if self.preselectedHackathonId != nil {
                        // Hackathon was filtered out — user already has a team for it; keep locked
                        hackathonDropdownButton.isEnabled = false
                        hackathonDropdownButton.alpha = 0.6
                    }
                }
                
                // Update dropdown button with fresh data
                updateHackathonButton()
            }
        }
    }
    
    // MARK: - IBActions
    @IBAction func cancelTapped(_ sender: UIBarButtonItem) {
        dismiss(animated: true)
    }
    
    @IBAction func uploadLogoTapped(_ sender: UIButton) {
        dismissKeyboard()
        imagePickerHelper?.presentImagePicker { [weak self] image in
            guard let self = self else { return }
            self.selectedTeamImage = image
            self.teamLogoImageView.image = image
            self.teamLogoImageView.contentMode = .scaleAspectFill
            self.teamLogoImageView.tintColor = nil
        }
    }
    
    @IBAction func createTeamTapped(_ sender: UIButton) {
        AuthGate.requireAuth(from: self) { [weak self] in
            guard let self = self else { return }
            self.dismissKeyboard()
            
            // Validate team name
            guard let teamName = self.teamNameTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines),
                  !teamName.isEmpty else {
                self.showAlert(title: "Error", message: "Please enter a team name")
                return
            }
            
            guard teamName.count <= self.maxNameLength else {
                self.showAlert(title: "Error", message: "Team name must be \(self.maxNameLength) characters or less")
                return
            }
            
            // Get current user
            guard let currentUser = UserDataModel.shared.getCurrentUser() else {
                self.showAlert(title: "Error", message: "Unable to get current user. Please log in again.")
                return
            }
            
            // Check if user already has a team for this hackathon (only if hackathon is selected)
            if let hackathon = self.selectedHackathon {
                if TeamDataModel.shared.isUserInTeamForHackathon(userId: currentUser.id, hackathonId: hackathon.id) {
                    self.showAlert(title: "Error", message: "You already have a team for this hackathon. You can only be in one team per hackathon.")
                    return
                }
            }
            
            // Get description (optional)
            var teamDescription: String? = nil
            if let descText = self.descriptionTextView.text,
               descText != "Add a description for your team...",
               !descText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                teamDescription = descText.trimmingCharacters(in: .whitespacesAndNewlines)
            }
            
            // Create the team with optional hackathon
            let team = Team(
                name: teamName,
                hackathonId: self.selectedHackathon?.id,
                leaderId: currentUser.id,
                memberIds: [currentUser.id],
                description: teamDescription,
                teamMembers: nil
            )
            
            Task {
                do {
                    var teamToSave = team
                    if let image = self.selectedTeamImage, let imageData = image.jpegData(compressionQuality: 0.8) {
                        teamToSave.teamIcon = try await SupabaseDataService.shared.uploadTeamIcon(imageData: imageData, fileName: "team_\(team.id.uuidString).jpg")
                    }
                    try await TeamDataModel.shared.addTeamInSupabase(teamToSave)
                    let leaderMember = TeamMemberDataModel.shared.createTeamMember(teamId: teamToSave.id, userId: currentUser.id, role: .leader)
                    try await SupabaseDataService.shared.insertTeamMember(leaderMember)
                    await MainActor.run {
                        self.delegate?.didCreateTeam(teamToSave)
                        if let hackathonId = teamToSave.hackathonId {
                            NotificationCenter.default.post(
                                name: .hackathonRegistrationDidChange,
                                object: nil,
                                userInfo: ["hackathonId": hackathonId]
                            )
                            NotificationCenter.default.post(
                                name: .hackathonRegistrationCompleted,
                                object: nil,
                                userInfo: ["hackathonId": hackathonId]
                            )
                        }
                        // In registration flow, return straight back to hackathon details.
                        if self.preselectedHackathonId != nil {
                            self.dismiss(animated: true)
                            return
                        }

                        let hackathonInfo = self.selectedHackathon != nil ? " for \(self.selectedHackathon!.name)" : ""
                        let alert = UIAlertController(title: "Success!", message: "Team '\(teamName)' has been created\(hackathonInfo)", preferredStyle: .alert)
                        alert.addAction(UIAlertAction(title: "OK", style: .default) { [weak self] _ in
                            self?.dismiss(animated: true)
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
    
    @IBAction func textFieldDidChange(_ sender: UITextField) {
        let count = teamNameTextField.text?.count ?? 0
        charCountLabel.text = "\(count)/\(maxNameLength)"
        
        if count >= maxNameLength * 9 / 10 {
            charCountLabel.textColor = UIColor(red: 1.0, green: 0.3, blue: 0.3, alpha: 1.0)
        } else {
            charCountLabel.textColor = UIColor(red: 0.6, green: 0.6, blue: 0.6, alpha: 1.0)
        }
        
        if count > maxNameLength {
            teamNameTextField.text = String(teamNameTextField.text?.prefix(maxNameLength) ?? "")
        }
    }
    
    @objc private func dismissKeyboard() {
        view.endEditing(true)
    }
    
    private func showAlert(title: String, message: String) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
    
    private func saveTeamImage(_ image: UIImage, for teamId: UUID) {
        guard let imageData = image.jpegData(compressionQuality: 0.8) else {
            print("❌ Error: Unable to convert image to JPEG data")
            return
        }
        
        let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let fileName = "team_\(teamId.uuidString).jpg"
        let filePath = documentsPath.appendingPathComponent(fileName)
        
        do {
            try imageData.write(to: filePath)
            print("✅ Team image saved to: \(filePath.path)")
            
            // Update team with icon filename
            if var team = TeamDataModel.shared.getTeam(by: teamId) {
                team.teamIcon = fileName
                TeamDataModel.shared.updateTeam(team)
                print("✅ Team icon filename updated in data model")
            }
        } catch {
            print("❌ Error saving team image: \(error)")
        }
    }
}

// MARK: - UITextFieldDelegate
extension CreateTeamSheetViewController: UITextFieldDelegate {
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        descriptionTextView.becomeFirstResponder()
        return true
    }
}

// MARK: - UITextViewDelegate
extension CreateTeamSheetViewController: UITextViewDelegate {
    func textViewDidBeginEditing(_ textView: UITextView) {
        if textView.text == "Add a description for your team..." {
            textView.text = ""
            textView.textColor = .white
        }
    }
    
    func textViewDidEndEditing(_ textView: UITextView) {
        if textView.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            textView.text = "Add a description for your team..."
            textView.textColor = UIColor(white: 0.6, alpha: 0.8)
        }
    }
    
    func textViewDidChange(_ textView: UITextView) {
        let count = textView.text.count
        descCharCountLabel.text = "\(count)/\(maxDescLength)"
        
        if count >= maxDescLength * 9 / 10 {
            descCharCountLabel.textColor = UIColor(red: 1.0, green: 0.3, blue: 0.3, alpha: 1.0)
        } else {
            descCharCountLabel.textColor = UIColor(red: 0.6, green: 0.6, blue: 0.6, alpha: 1.0)
        }
    }
    
    func textView(_ textView: UITextView, shouldChangeTextIn range: NSRange, replacementText text: String) -> Bool {
        let currentText = textView.text ?? ""
        guard let stringRange = Range(range, in: currentText) else { return false }
        let updatedText = currentText.replacingCharacters(in: stringRange, with: text)
        return updatedText.count <= maxDescLength
    }
}


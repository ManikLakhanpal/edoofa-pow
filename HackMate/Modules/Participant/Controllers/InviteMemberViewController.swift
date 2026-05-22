//
//  InviteMemberViewController.swift
//  HackMate
//
//  Created by Manik Lakhanpal on 18/12/25.
//

import UIKit

class InviteMemberViewController: UIViewController {
    
    // MARK: - IBOutlets
    @IBOutlet weak var containerView: UIView!
    @IBOutlet weak var titleLabel: UILabel!
    @IBOutlet weak var closeButton: UIButton!
    @IBOutlet weak var usernameLabel: UILabel!
    @IBOutlet weak var usernameTextField: UITextField!
    @IBOutlet weak var helperLabel: UILabel!
    @IBOutlet weak var sendInviteButton: UIButton!
    
    // MARK: - Properties
    var team: Team?
    var onInviteSent: (() -> Void)?
    
    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        setupTextFieldPadding()
        setupActions()
    }
    
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        usernameTextField.becomeFirstResponder()
    }
    
    // MARK: - Setup
    private func setupTextFieldPadding() {
        // Add padding to text field
        usernameTextField.leftView = UIView(frame: CGRect(x: 0, y: 0, width: 16, height: 50))
        usernameTextField.leftViewMode = .always
        usernameTextField.rightView = UIView(frame: CGRect(x: 0, y: 0, width: 16, height: 50))
        usernameTextField.rightViewMode = .always
        
        // Set attributed placeholder
        usernameTextField.attributedPlaceholder = NSAttributedString(
            string: "Enter username",
            attributes: [NSAttributedString.Key.foregroundColor: UIColor(red: 0.60, green: 0.60, blue: 0.60, alpha: 0.6)]
        )
    }
    
    private func setupActions() {
        // Tap gesture to dismiss keyboard when tapping outside
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(dismissKeyboard))
        tapGesture.cancelsTouchesInView = false
        view.addGestureRecognizer(tapGesture)
    }
    
    // MARK: - IBActions
    @IBAction func closeButtonTapped(_ sender: UIButton) {
        dismiss(animated: true)
    }
    
    @objc private func dismissKeyboard() {
        view.endEditing(true)
    }
    
    @IBAction func sendInviteButtonTapped(_ sender: UIButton) {
        guard let username = usernameTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines),
              !username.isEmpty else {
            showAlert(title: "Invalid Username", message: "Please enter a username.")
            return
        }
        
        guard let team = team else {
            showAlert(title: "Error", message: "Team information not found.")
            return
        }
        
        // Show loading state
        sendInviteButton.isEnabled = false
        sendInviteButton.configuration?.title = "Searching..."
        
        Task {
            do {
                // 1. Try local cache first (case-insensitive), then fall back to Supabase
                let invitedUser: User
                if let localUser = UserDataModel.shared.getAllUsers().first(where: {
                    $0.username.lowercased() == username.lowercased()
                }) {
                    invitedUser = localUser
                } else if let remoteUser = try await SupabaseDataService.shared.fetchUserByUsername(username) {
                    // Cache for future use
                    UserDataModel.shared.addUser(remoteUser)
                    invitedUser = remoteUser
                } else {
                    await showAlertAsync(title: "User Not Found", message: "No user found with username '\(username)'.")
                    return
                }
                
                // 2. Can't invite yourself
                if invitedUser.id == UserDataModel.shared.getCurrentUser()?.id {
                    await showAlertAsync(title: "Invalid", message: "You can't invite yourself.")
                    return
                }
                
                // 3. Check if already a member
                if team.memberIds.contains(invitedUser.id) {
                    await showAlertAsync(title: "Already a Member", message: "\(invitedUser.username) is already a member of this team.")
                    return
                }
                
                // 4. Check team capacity (only if hackathon is assigned)
                if let hackathonId = team.hackathonId,
                   let hackathon = HackathonDataModel.shared.getHackathon(by: hackathonId) {
                    if team.memberIds.count >= hackathon.teamSize {
                        await showAlertAsync(title: "Team Full", message: "This team is already full.")
                        return
                    }
                }
                
                // 5. Check for existing pending invitation
                let existingRequests = TeamJoinRequestDataModel.shared.getPendingRequests(forTeam: team.id)
                if existingRequests.contains(where: { $0.userId == invitedUser.id }) {
                    await showAlertAsync(title: "Invitation Pending", message: "\(invitedUser.username) already has a pending invitation to this team.")
                    return
                }
                
                // 6. Create the join request and notification
                _ = TeamJoinRequestDataModel.shared.createJoinRequest(
                    teamId: team.id,
                    userId: invitedUser.id
                )
                _ = NotificationDataModel.shared.createNotification(
                    username: invitedUser.username,
                    title: "Team Invitation",
                    message: "You've been invited to join \(team.name)",
                    type: .team,
                    relatedId: team.id
                )
                
                await showSuccessAlertAsync(username: invitedUser.username)
                
            } catch {
                await showAlertAsync(title: "Error", message: error.localizedDescription)
            }
        }
    }
    
    private func showAlert(title: String, message: String) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
    
    @MainActor
    private func showAlertAsync(title: String, message: String) {
        sendInviteButton.isEnabled = true
        sendInviteButton.configuration?.title = "Send Invite"
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
    
    private func showSuccessAlert(username: String) {
        let alert = UIAlertController(
            title: "Invitation Sent!",
            message: "An invitation has been sent to \(username). They will be notified.",
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "OK", style: .default) { [weak self] _ in
            self?.onInviteSent?()
            self?.dismiss(animated: true)
        })
        present(alert, animated: true)
    }
    
    @MainActor
    private func showSuccessAlertAsync(username: String) {
        sendInviteButton.isEnabled = true
        sendInviteButton.configuration?.title = "Send Invite"
        let alert = UIAlertController(
            title: "Invitation Sent!",
            message: "An invitation has been sent to \(username). They will be notified.",
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "OK", style: .default) { [weak self] _ in
            self?.onInviteSent?()
            self?.dismiss(animated: true)
        })
        present(alert, animated: true)
    }
}

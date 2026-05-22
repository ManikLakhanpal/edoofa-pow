//
//  TeamViewController.swift
//  HackMate
//
//  Created by Ketan Sharma on 24/11/25.
//

import UIKit

class TeamViewController: UIViewController {
    
    // MARK: - Outlets
    @IBOutlet weak var scrollView: UIScrollView!
    @IBOutlet weak var contentView: UIView!
    
    // Team Header Section
    @IBOutlet weak var hackathonLabel: UILabel!
    @IBOutlet weak var teamNameLabel: UILabel!
    @IBOutlet weak var createdDateLabel: UILabel!
    @IBOutlet weak var teamDescriptionLabel: UILabel!
    @IBOutlet weak var hackathonTagButton: UIButton!
    
    // Team Members Section
    @IBOutlet weak var teamMembersLabel: UILabel!
    @IBOutlet weak var membersStackView: UIStackView!
    
    // Invite Section
    @IBOutlet weak var usernameTextField: UITextField!
    @IBOutlet weak var sendInviteButton: UIButton!
    @IBOutlet weak var copyInviteLinkButton: UIButton!
    @IBOutlet weak var viewJoinRequestsButton: UIButton!
    
    // Timeline Section
    @IBOutlet weak var timelineLabel: UILabel!
    @IBOutlet weak var registrationLabel: UILabel!
    @IBOutlet weak var submissionLabel: UILabel!
    
    // MARK: - Properties
        var team: Team?
        var teamImage: UIImage?
        var members: [TeamMember] = []
        
        // MARK: - Lifecycle
        override func viewDidLoad() {
            super.viewDidLoad()
            setupUI()
            loadTeamData()
            createSampleJoinRequests()
            updateJoinRequestBadge()
        }
        
        override func viewWillAppear(_ animated: Bool) {
            super.viewWillAppear(animated)
            updateJoinRequestBadge()
        }
        
        // MARK: - Setup
        private func setupUI() {
            title = "Team Page"
            view.backgroundColor = UIColor(red: 0.063, green: 0.067, blue: 0.114, alpha: 1.0)
            
            usernameTextField?.layer.cornerRadius = 10
            usernameTextField?.layer.masksToBounds = true
            usernameTextField?.leftView = UIView(frame: CGRect(x: 0, y: 0, width: 16, height: 0))
            usernameTextField?.leftViewMode = .always
            usernameTextField?.rightView = UIView(frame: CGRect(x: 0, y: 0, width: 16, height: 0))
            usernameTextField?.rightViewMode = .always
            
            sendInviteButton?.layer.cornerRadius = 12
            sendInviteButton?.layer.masksToBounds = true
            
            copyInviteLinkButton?.layer.cornerRadius = 12
            copyInviteLinkButton?.layer.masksToBounds = true
            copyInviteLinkButton?.layer.borderWidth = 1.5
            copyInviteLinkButton?.layer.borderColor = UIColor(red: 0.357, green: 0.388, blue: 0.918, alpha: 1.0).cgColor
            
            viewJoinRequestsButton?.layer.cornerRadius = 12
            viewJoinRequestsButton?.layer.masksToBounds = true
            
            hackathonTagButton?.layer.cornerRadius = 12
            hackathonTagButton?.layer.masksToBounds = true
        }
        
        private func loadTeamData() {
            if let team = team {
                
                hackathonLabel?.text = "Hackathon"
                teamNameLabel?.text = team.name
                createdDateLabel?.text = "Created just now"
                hackathonTagButton?.setTitle("Hackathon", for: .normal)
                
                if let description = team.description, !description.isEmpty {
                    teamDescriptionLabel?.text = description
                    teamDescriptionLabel?.isHidden = false
                } else {
                    teamDescriptionLabel?.isHidden = true
                }
                
                // Load team members - show current user as leader
                if let teamMembers = team.teamMembers, !teamMembers.isEmpty {
                    // TODO: Look up actual user details from userId
                    // For now, show the current user as leader
                    let currentUserName = UserDataModel.shared.getCurrentUser()?.fullName ?? "Team Leader"
                    addMemberCard(name: currentUserName, isOnline: true)
                } else {
                    // No members yet, show current user as leader
                    let currentUserName = UserDataModel.shared.getCurrentUser()?.fullName ?? "Team Leader"
                    addMemberCard(name: currentUserName, isOnline: true)
                }
                
            } else {
                hackathonLabel?.text = "Hackathon"
                teamNameLabel?.text = "Team Phoenix"
                createdDateLabel?.text = "Created just now"
                teamDescriptionLabel?.isHidden = true
                
                addMemberCard(name: "Sophia Carter", isOnline: true)
            }
            
            registrationLabel?.text = "Registration closes"
            submissionLabel?.text = "Submission deadline"
        }
        
        private func addMemberCard(name: String, isOnline: Bool) {
            let memberView = createMemberCardView(name: name, isOnline: isOnline)
            membersStackView?.addArrangedSubview(memberView)
        }
        
        private func createMemberCardView(name: String, isOnline: Bool) -> UIView {
            
            let containerView = UIView()
            containerView.translatesAutoresizingMaskIntoConstraints = false
            containerView.backgroundColor = UIColor(red: 0.102, green: 0.106, blue: 0.188, alpha: 1.0)
            containerView.layer.cornerRadius = 12
            containerView.layer.masksToBounds = true
            
            let avatarContainer = UIView()
            avatarContainer.translatesAutoresizingMaskIntoConstraints = false
            
            let avatarImageView = UIImageView()
            avatarImageView.translatesAutoresizingMaskIntoConstraints = false
            avatarImageView.image = UIImage(systemName: "person.fill")
            avatarImageView.layer.cornerRadius = 20
            avatarImageView.layer.masksToBounds = true
            avatarImageView.contentMode = .scaleAspectFill
            
            let statusView = UIView()
            statusView.translatesAutoresizingMaskIntoConstraints = false
            statusView.backgroundColor = isOnline ? UIColor(red: 0.0, green: 0.8, blue: 0.4, alpha: 1.0) : UIColor.gray
            statusView.layer.cornerRadius = 6
            statusView.layer.borderWidth = 2
            statusView.layer.borderColor = UIColor(red: 0.102, green: 0.106, blue: 0.188, alpha: 1.0).cgColor
            
            let nameLabel = UILabel()
            nameLabel.translatesAutoresizingMaskIntoConstraints = false
            nameLabel.text = name
            nameLabel.textColor = .white
            nameLabel.font = UIFont.systemFont(ofSize: 16, weight: .medium)
            
            avatarContainer.addSubview(avatarImageView)
            avatarContainer.addSubview(statusView)
            containerView.addSubview(avatarContainer)
            containerView.addSubview(nameLabel)
            
            NSLayoutConstraint.activate([
                containerView.heightAnchor.constraint(equalToConstant: 60),
                
                avatarContainer.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 16),
                avatarContainer.centerYAnchor.constraint(equalTo: containerView.centerYAnchor),
                avatarContainer.widthAnchor.constraint(equalToConstant: 40),
                avatarContainer.heightAnchor.constraint(equalToConstant: 40),
                
                avatarImageView.topAnchor.constraint(equalTo: avatarContainer.topAnchor),
                avatarImageView.leadingAnchor.constraint(equalTo: avatarContainer.leadingAnchor),
                avatarImageView.trailingAnchor.constraint(equalTo: avatarContainer.trailingAnchor),
                avatarImageView.bottomAnchor.constraint(equalTo: avatarContainer.bottomAnchor),
                
                statusView.trailingAnchor.constraint(equalTo: avatarImageView.trailingAnchor, constant: 2),
                statusView.bottomAnchor.constraint(equalTo: avatarImageView.bottomAnchor, constant: 2),
                statusView.widthAnchor.constraint(equalToConstant: 12),
                statusView.heightAnchor.constraint(equalToConstant: 12),
                
                nameLabel.leadingAnchor.constraint(equalTo: avatarContainer.trailingAnchor, constant: 12),
                nameLabel.centerYAnchor.constraint(equalTo: containerView.centerYAnchor),
                nameLabel.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -16)
            ])
            
            return containerView
        }
        
        // MARK: - Actions
        @IBAction func sendInviteTapped(_ sender: UIButton) {
            guard let username = usernameTextField?.text, !username.isEmpty else {
                showAlert(title: "Error", message: "Please enter a username")
                return
            }
            
            showAlert(title: "Invite Sent", message: "Invitation sent to \(username)")
            usernameTextField?.text = ""
        }
        
        @IBAction func copyInviteLinkTapped(_ sender: UIButton) {
            let inviteLink = "https://hackmate.app/team/\(team?.id.uuidString ?? "invite")"
            UIPasteboard.general.string = inviteLink
            
            showAlert(title: "Link Copied", message: "Invite link copied to clipboard")
        }
        
        @IBAction func viewJoinRequestsTapped(_ sender: UIButton) {
            performSegue(withIdentifier: "uQz-7Z-MBj", sender: self)
        }
        
        // MARK: - Navigation
        override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
            if segue.identifier == "uQz-7Z-MBj",
               let destinationVC = segue.destination as? ViewJoinRequestViewController {
                destinationVC.teamId = team?.id
            }
        }
        
        // MARK: - Sample Data
        private func createSampleJoinRequests() {
            let users = UserDataModel.shared.getAllUsers()
            var teamToUse = team
            
            if teamToUse == nil, let firstTeam = TeamDataModel.shared.getAllTeams().first {
                teamToUse = firstTeam
                self.team = firstTeam
            }
            
            guard let team = teamToUse, users.count >= 3 else { return }
            
            let existing = TeamJoinRequestDataModel.shared.getPendingRequests(forTeam: team.id)
            
            if existing.isEmpty {
                for i in 0..<min(3, users.count) {
                    let hoursAgo = Double(i + 1) * 2.5
                    let request = TeamJoinRequest(
                        teamId: team.id,
                        userId: users[i].id,
                        status: .pending,
                        requestedAt: Date().addingTimeInterval(-hoursAgo * 3600)
                    )
                    TeamJoinRequestDataModel.shared.addJoinRequest(request)
                }
            }
        }
        
        // MARK: - Badge Update
        private func updateJoinRequestBadge() {
            guard let teamId = team?.id else { return }
            
            let pending = TeamJoinRequestDataModel.shared.getPendingRequests(forTeam: teamId).count
            
            if pending > 0 {
                viewJoinRequestsButton?.setTitle("View Join Requests (\(pending))", for: .normal)
            } else {
                viewJoinRequestsButton?.setTitle("View Join Requests", for: .normal)
            }
        }
        
        private func showAlert(title: String, message: String) {
            let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "OK", style: .default))
            present(alert, animated: true)
        }
    }

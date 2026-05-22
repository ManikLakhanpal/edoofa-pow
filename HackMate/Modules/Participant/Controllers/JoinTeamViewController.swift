//
//  JoinTeamViewController.swift
//  HackMate
//
//  Created by Aniket Singla on 25/11/25.
//

import UIKit

// Simple struct to pass team data from FindTeamViewController
struct TeamDisplayData {
    let id: UUID
    let name: String
    let category: String
    let currentMembers: Int
    let maxMembers: Int
    let hackathonId: UUID?
}

class JoinTeamViewController: UIViewController {
    
    // MARK: - IBOutlets
    @IBOutlet weak var teamImageView: UIImageView!
    @IBOutlet weak var teamNameLabel: UILabel!
    @IBOutlet weak var categoryButton: UIButton!
    @IBOutlet weak var memberCountLabel: UILabel!
    @IBOutlet weak var skillsCollectionView: UICollectionView!
    @IBOutlet weak var membersStackView: UIStackView!
    @IBOutlet weak var joinButton: UIButton!
    
    // MARK: - Properties
    var teamData: TeamDisplayData?
    /// Hackathon context passed from HackathonDetailsVC — used to register an unlinked team
    var contextHackathonId: UUID?
    
    // Track request state
    private var hasRequestedToJoin = false
    
    // Skills from team members
    private var teamSkills: [String] = []
    
    // Team members from data model
    private var teamMembers: [(user: User, role: TeamMember.TeamRole)] = []
    
    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        
        loadTeamData()
        setupUI()
        setupSkillsCollectionView()
        setupMemberCards()
    }
    
    // MARK: - Data Loading
    private func loadTeamData() {
        guard let teamData = teamData else { return }
        
        // Get team members from data model
        let members = TeamMemberDataModel.shared.getMembers(forTeam: teamData.id)
        
        teamMembers.removeAll()
        var allSkills: Set<String> = []
        
        for member in members {
            if let user = UserDataModel.shared.getAllUsers().first(where: { $0.id == member.userId }) {
                teamMembers.append((user: user, role: member.role))
                // Collect skills from all members
                if let skills = user.skills {
                    allSkills.formUnion(skills)
                }
            }
        }
        
        // Sort: leader first, then by name
        teamMembers.sort { member1, member2 in
            if member1.role == .leader && member2.role != .leader {
                return true
            } else if member1.role != .leader && member2.role == .leader {
                return false
            } else {
                return member1.user.fullName < member2.user.fullName
            }
        }
        
        teamSkills = Array(allSkills).prefix(6).map { $0 }
        
        // Default skills if none found
        if teamSkills.isEmpty {
            teamSkills = ["Swift", "iOS", "Development"]
        }
        
        // Determine button state based on user's relationship to the team
        if let currentUser = UserDataModel.shared.getCurrentUser() {
            let isAlreadyMember = teamMembers.contains { $0.user.id == currentUser.id }
            
            if isAlreadyMember {
                // Check if the user is the leader AND team has no hackathon — offer to register
                let isLeader = teamMembers.first(where: { $0.user.id == currentUser.id })?.role == .leader
                let teamHasNoHackathon = (teamData.hackathonId == nil)
                
                if isLeader && teamHasNoHackathon, contextHackathonId != nil {
                    updateButtonToRegisterTeam()
                } else {
                    // Already a plain member — nothing to do
                    joinButton.isHidden = true
                }
            } else {
                // Check for an existing pending join request
                let existingRequests = TeamJoinRequestDataModel.shared.getRequests(forUser: currentUser.id)
                let hasPendingRequest = existingRequests.contains { request in
                    request.teamId == teamData.id && request.status == .pending
                }
                if hasPendingRequest {
                    updateButtonToPending()
                }
            }
        }
    }
    
    // MARK: - Setup
    private func setupUI() {
        guard let teamData = teamData else { return }
        
        // Update UI with team data
        teamNameLabel.text = teamData.name
        categoryButton.setTitle(teamData.category, for: .normal)
        memberCountLabel.text = "\(teamData.currentMembers) / \(teamData.maxMembers) Members"
        
        // Set navigation title
        navigationItem.title = teamData.name
    }
    
    private func setupSkillsCollectionView() {
        skillsCollectionView.delegate = self
        skillsCollectionView.dataSource = self
        
        // Disable user interaction - non-interactive tags
        skillsCollectionView.isUserInteractionEnabled = false
        
        // Set flow layout properties
        if let layout = skillsCollectionView.collectionViewLayout as? UICollectionViewFlowLayout {
            layout.scrollDirection = .horizontal
            layout.estimatedItemSize = UICollectionViewFlowLayout.automaticSize
            layout.minimumInteritemSpacing = 8
            layout.minimumLineSpacing = 8
        }
    }
    
    private func setupMemberCards() {
        // Clear any existing views
        membersStackView.arrangedSubviews.forEach { $0.removeFromSuperview() }
        
        // Create member cards from actual team members
        for member in teamMembers {
            let memberCard = createMemberCardView(user: member.user, role: member.role)
            membersStackView.addArrangedSubview(memberCard)
        }
    }
    
    private func createMemberCardView(user: User, role: TeamMember.TeamRole) -> UIView {
        let containerView = UIView()
        containerView.backgroundColor = UIColor(red: 0.102, green: 0.106, blue: 0.188, alpha: 1.0) // #1A1B30
        containerView.layer.cornerRadius = 12
        containerView.translatesAutoresizingMaskIntoConstraints = false
        
        // Avatar view with initials
        let avatarView = UIView()
        avatarView.backgroundColor = getColorForName(user.fullName)
        avatarView.layer.cornerRadius = 20
        avatarView.clipsToBounds = true
        avatarView.translatesAutoresizingMaskIntoConstraints = false
        
        // Initials label
        let initialsLabel = UILabel()
        initialsLabel.text = getInitials(from: user.fullName)
        initialsLabel.textColor = .white
        initialsLabel.font = UIFont.systemFont(ofSize: 14, weight: .semibold)
        initialsLabel.textAlignment = .center
        initialsLabel.translatesAutoresizingMaskIntoConstraints = false
        
        avatarView.addSubview(initialsLabel)
        
        // Name label
        let nameLabel = UILabel()
        nameLabel.text = user.fullName
        nameLabel.textColor = .white
        nameLabel.font = UIFont.systemFont(ofSize: 16, weight: .medium)
        nameLabel.translatesAutoresizingMaskIntoConstraints = false
        
        // Add subviews
        containerView.addSubview(avatarView)
        containerView.addSubview(nameLabel)
        
        // Leader badge if applicable
        if role == .leader {
            let leaderBadge = UILabel()
            leaderBadge.text = "Leader"
            leaderBadge.textColor = .white
            leaderBadge.font = UIFont.systemFont(ofSize: 12, weight: .semibold)
            leaderBadge.textAlignment = .center
            leaderBadge.backgroundColor = UIColor(red: 0.33, green: 0.38, blue: 0.96, alpha: 1.0)
            leaderBadge.layer.cornerRadius = 10
            leaderBadge.clipsToBounds = true
            leaderBadge.translatesAutoresizingMaskIntoConstraints = false
            
            containerView.addSubview(leaderBadge)
            
            NSLayoutConstraint.activate([
                leaderBadge.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -16),
                leaderBadge.centerYAnchor.constraint(equalTo: containerView.centerYAnchor),
                leaderBadge.widthAnchor.constraint(equalToConstant: 66),
                leaderBadge.heightAnchor.constraint(equalToConstant: 20)
            ])
        }
        
        // Constraints
        NSLayoutConstraint.activate([
            containerView.heightAnchor.constraint(equalToConstant: 60),
            
            avatarView.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 16),
            avatarView.centerYAnchor.constraint(equalTo: containerView.centerYAnchor),
            avatarView.widthAnchor.constraint(equalToConstant: 40),
            avatarView.heightAnchor.constraint(equalToConstant: 40),
            
            initialsLabel.centerXAnchor.constraint(equalTo: avatarView.centerXAnchor),
            initialsLabel.centerYAnchor.constraint(equalTo: avatarView.centerYAnchor),
            
            nameLabel.leadingAnchor.constraint(equalTo: avatarView.trailingAnchor, constant: 12),
            nameLabel.centerYAnchor.constraint(equalTo: containerView.centerYAnchor)
        ])
        
        return containerView
    }
    
    private func getInitials(from name: String) -> String {
        let components = name.components(separatedBy: " ")
        let initials = components.prefix(2).compactMap { $0.first }.map { String($0).uppercased() }
        return initials.joined()
    }
    
    private func getColorForName(_ name: String) -> UIColor {
        let hash = abs(name.hashValue)
        let colors: [UIColor] = [
            UIColor(red: 0.33, green: 0.38, blue: 0.96, alpha: 1.0), // Blue
            UIColor(red: 0.55, green: 0.38, blue: 0.96, alpha: 1.0), // Purple
            UIColor(red: 0.96, green: 0.26, blue: 0.21, alpha: 1.0), // Red
            UIColor(red: 0.30, green: 0.69, blue: 0.31, alpha: 1.0), // Green
            UIColor(red: 1.0, green: 0.76, blue: 0.03, alpha: 1.0),  // Yellow/Orange
            UIColor(red: 0.20, green: 0.60, blue: 0.86, alpha: 1.0), // Light Blue
        ]
        return colors[hash % colors.count]
    }
    
    // MARK: - Actions
    @IBAction func requestToJoinTapped(_ sender: UIButton) {
        guard let teamData = teamData,
              let currentUser = UserDataModel.shared.getCurrentUser() else { return }
        
        // If the button is acting as "Register This Team", handle that flow
        if joinButton.tag == 99 {
            registerTeamForHackathon(teamId: teamData.id, currentUser: currentUser)
            return
        }
        
        // Check if user is already in a team for this hackathon (only if hackathon is assigned)
        if let hackathonId = teamData.hackathonId,
           TeamDataModel.shared.isUserInTeamForHackathon(userId: currentUser.id, hackathonId: hackathonId) {
            showAlert(title: "Cannot Join", message: "You are already part of a team for this hackathon. You can only be in one team per hackathon.")
            return
        }
        
        // Check if team is full
        if teamData.currentMembers >= teamData.maxMembers {
            showAlert(title: "Team Full", message: "This team has reached its maximum capacity.")
            return
        }
        
        // Send join request instead of directly joining
        sendJoinRequest(teamId: teamData.id, userId: currentUser.id)
    }
    
    private func registerTeamForHackathon(teamId: UUID, currentUser: User) {
        guard let hackathonId = contextHackathonId,
              var team = TeamDataModel.shared.getTeam(by: teamId) else { return }
        
        // Disable the button to prevent double-taps
        joinButton.isEnabled = false
        joinButton.setTitle("Registering...", for: .normal)
        
        // Link the team to the hackathon
        team.hackathonId = hackathonId
        
        Task {
            do {
                try await TeamDataModel.shared.updateTeamInSupabase(team)
                await MainActor.run {
                    NotificationCenter.default.post(
                        name: .hackathonRegistrationDidChange,
                        object: nil,
                        userInfo: ["hackathonId": hackathonId]
                    )
                    let alert = UIAlertController(
                        title: "Registered!",
                        message: "Your team \"\(team.name)\" has been registered for the hackathon.",
                        preferredStyle: .alert
                    )
                    alert.addAction(UIAlertAction(title: "OK", style: .default) { [weak self] _ in
                        self?.navigationController?.popToRootViewController(animated: true)
                    })
                    present(alert, animated: true)
                }
            } catch {
                await MainActor.run {
                    // Re-enable button on failure
                    joinButton.isEnabled = true
                    updateButtonToRegisterTeam()
                    showAlert(title: "Registration Failed", message: error.localizedDescription)
                }
            }
        }
    }
    
    
    private func sendJoinRequest(teamId: UUID, userId: UUID) {
        // Get current user for notification message
        guard let currentUser = UserDataModel.shared.getCurrentUser(),
              let team = TeamDataModel.shared.getTeam(by: teamId) else {
            showAlert(title: "Error", message: "Unable to send join request. Please try again.")
            return
        }
        
        // Get team leader user to get their username
        guard let teamLeader = UserDataModel.shared.getAllUsers().first(where: { $0.id == team.leaderId }) else {
            showAlert(title: "Error", message: "Unable to find team leader.")
            return
        }
        
        // Create join request in data model
        let request = TeamJoinRequestDataModel.shared.createJoinRequest(
            teamId: teamId,
            userId: userId
        )
        
        // Send notification to team leader
        _ = NotificationDataModel.shared.createNotification(
            username: teamLeader.username,
            title: "New Join Request",
            message: "\(currentUser.fullName) wants to join \(team.name)",
            type: .team,
            actionTitle: "View Request",
            relatedId: teamId
        )
        
        // Show success alert
        let alert = UIAlertController(
            title: "Request Sent",
            message: "Your join request has been sent to the team leader.",
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "OK", style: .default) { [weak self] _ in
            self?.updateButtonToPending()
        })
        present(alert, animated: true)
    }

    
    private func updateButtonToPending() {
        hasRequestedToJoin = true
        joinButton.setTitle("Pending for Approval", for: .normal)
        joinButton.backgroundColor = UIColor(red: 0.4, green: 0.4, blue: 0.4, alpha: 1.0)
        joinButton.isEnabled = false
        joinButton.isHidden = false
    }
    
    private func updateButtonToRegisterTeam() {
        joinButton.tag = 99  // flag to distinguish from join-request taps
        joinButton.setTitle("Register This Team", for: .normal)
        joinButton.backgroundColor = UIColor(red: 0.33, green: 0.38, blue: 0.96, alpha: 1.0)
        joinButton.isEnabled = true
        joinButton.isHidden = false
    }
    
    private func updateButtonToJoined() {
        // Update button appearance to green "Joined"
        joinButton.setTitle("Joined", for: .normal)
        joinButton.backgroundColor = UIColor(red: 0.30, green: 0.69, blue: 0.31, alpha: 1.0) // Green
        joinButton.isEnabled = false
    }
    
    private func showAlert(title: String, message: String) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
}

// MARK: - UICollectionViewDataSource
extension JoinTeamViewController: UICollectionViewDataSource {
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return teamSkills.count
    }
    
    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        guard let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "SkillTagCell", for: indexPath) as? SkillTagCell else {
            return UICollectionViewCell()
        }
        
        let skill = teamSkills[indexPath.item]
        cell.configure(with: skill, isSelected: false)
        
        return cell
    }
}

// MARK: - UICollectionViewDelegate
extension JoinTeamViewController: UICollectionViewDelegate {
    // No selection - non-interactive tags
}

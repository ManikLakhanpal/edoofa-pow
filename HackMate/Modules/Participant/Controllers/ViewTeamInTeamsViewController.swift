//
//  ViewTeamInTeamsViewController.swift
//  HackMate
//
//  Created by Aniket Singla on 15/12/25.
//

import UIKit

class ViewTeamInTeamsViewController: UIViewController {
    
    // MARK: - IBOutlets
    @IBOutlet weak var contentScrollView: UIScrollView!
    @IBOutlet weak var teamLogoImageView: UIImageView!
    @IBOutlet weak var teamNameLabel: UILabel!
    @IBOutlet weak var hackathonNameLabel: UILabel!
    @IBOutlet weak var memberCountLabel: UILabel!
    @IBOutlet weak var createdDateLabel: UILabel!
    @IBOutlet weak var maxMembersLabel: UILabel!
    @IBOutlet weak var membersTableView: UITableView!
    @IBOutlet weak var viewHackathonButton: UIButton!
    @IBOutlet weak var leaveTeamButton: UIButton!
    @IBOutlet weak var addMemberButton: UIButton!
    @IBOutlet weak var viewJoinRequestsButton: UIButton!
    
    /// Height constraint on the members table — updated dynamically after data loads
    private var membersTableHeightConstraint: NSLayoutConstraint?
    /// Top constraint of "Team Information" header — rewired to skip the join-requests button when hidden
    private var teamInfoHeaderTopConstraint: NSLayoutConstraint?
    
    // MARK: - Properties
    var team: Team?
    var hackathon: Hackathon?
    private var members: [(user: User, role: TeamMember.TeamRole)] = []
    /// Called after the user successfully leaves or deletes the team.
    /// The parent sets this to reload/clear the My Team tab.
    var onTeamLeft: (() -> Void)?

    /// When true, hides action buttons (leave, add member, join requests, view hackathon) for organizer read-only view.
    var isOrganizerView: Bool = false
    
    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        findDynamicConstraints()
        setupUI()
        loadTeamData()
        setupTableView()
        // When embedded in Hackathon Details (My Team tab), disable inner scroll to avoid nested scrolling
        if parent is HackathonTeamsViewController {
            contentScrollView?.isScrollEnabled = false
        }
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        // Re-fetch team members from Supabase so newly accepted invitees appear immediately
        Task {
            do {
                try await TeamMemberDataModel.shared.fetchTeamMembersFromSupabase()
                // Also refresh the team itself (memberIds may have changed)
                if let teamId = team?.id,
                   let freshTeam = try await SupabaseDataService.shared.fetchTeam(id: teamId) {
                    team = freshTeam
                }
            } catch {}
            await MainActor.run { loadTeamData() }
        }
    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        // When embedded in Hackathon Details, report content height so container can size dynamically
        if let parent = parent as? HackathonTeamsViewController,
           let scrollView = contentScrollView {
            let height = scrollView.contentSize.height
            NotificationCenter.default.post(
                name: .hackathonTabContentHeightDidChange,
                object: nil,
                userInfo: ["height": height, "viewController": parent]
            )
        }
    }
    
    // MARK: - Setup
    private func setupUI() {
        // Background color #121221
        view.backgroundColor = UIColor(red: 0.071, green: 0.071, blue: 0.129, alpha: 1.0)
        
        // Navigation bar styling
        navigationController?.navigationBar.prefersLargeTitles = false
        navigationItem.title = "Team Details"
        
        let appearance = UINavigationBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = UIColor(red: 0.071, green: 0.071, blue: 0.129, alpha: 1.0)
        appearance.titleTextAttributes = [.foregroundColor: UIColor.white]
        
        navigationController?.navigationBar.standardAppearance = appearance
        navigationController?.navigationBar.scrollEdgeAppearance = appearance
        navigationController?.navigationBar.tintColor = .white
        
        // Configure View Hackathon button (blue)
        viewHackathonButton.backgroundColor = UIColor(red: 0.33, green: 0.38, blue: 0.96, alpha: 1.0)
        viewHackathonButton.setTitleColor(.white, for: .normal)
        viewHackathonButton.layer.cornerRadius = 12
        viewHackathonButton.titleLabel?.font = UIFont.systemFont(ofSize: 16, weight: .semibold)
        
        // Configure Leave Team button (red)
        leaveTeamButton.backgroundColor = UIColor(red: 0.96, green: 0.26, blue: 0.21, alpha: 1.0)
        leaveTeamButton.setTitleColor(.white, for: .normal)
        leaveTeamButton.layer.cornerRadius = 12
        leaveTeamButton.titleLabel?.font = UIFont.systemFont(ofSize: 16, weight: .semibold)
        
        // Text colors
        teamNameLabel.textColor = .white
        hackathonNameLabel.textColor = UIColor(red: 0.60, green: 0.60, blue: 0.60, alpha: 1.0)
        memberCountLabel.textColor = UIColor(red: 0.60, green: 0.60, blue: 0.60, alpha: 1.0)
        createdDateLabel.textColor = .white
        maxMembersLabel.textColor = .white
        
        // Configure add member button visibility (only show for team leader, hide for organizer)
        updateAddMemberButtonVisibility()

        // Organizer view: hide all action buttons for read-only mode
        if isOrganizerView {
            viewHackathonButton.isHidden = true
            leaveTeamButton.isHidden = true
        }

        // Configure View Join Requests button
        viewJoinRequestsButton.backgroundColor = UIColor(red: 0.33, green: 0.38, blue: 0.96, alpha: 1.0)
        viewJoinRequestsButton.setTitleColor(.white, for: .normal)
        viewJoinRequestsButton.layer.cornerRadius = 12
        viewJoinRequestsButton.titleLabel?.font = UIFont.systemFont(ofSize: 16, weight: .semibold)
        updateViewJoinRequestsButtonVisibility()
    }
    
    private func setupTableView() {
        membersTableView.delegate = self
        membersTableView.dataSource = self
        membersTableView.backgroundColor = .clear
        membersTableView.separatorStyle = .none
        membersTableView.rowHeight = 70
        membersTableView.isScrollEnabled = false
    }
    
    private func loadTeamData() {
        guard let team = team else { return }
        
        // Load team logo
        loadTeamLogo()
        
        // Load hackathon if not already set
        if hackathon == nil, let hackathonId = team.hackathonId {
            hackathon = HackathonDataModel.shared.getHackathon(by: hackathonId)
        }
        
        // Set team name
        teamNameLabel.text = team.name
        
        // Set hackathon name (handle optional hackathon)
        if let hackathon = hackathon {
            hackathonNameLabel.text = "Hackathon: \(hackathon.name)"
            viewHackathonButton.isHidden = isOrganizerView  // Organizer: hide; they're already in their hackathon
        } else {
            hackathonNameLabel.text = "No hackathon assigned"
            viewHackathonButton.isHidden = true
        }
        
        // Load members data
        loadMembers()
        
        // Set member count (e.g., "3 of 4 members")
        let currentCount = members.count
        let maxCount = hackathon?.teamSize ?? 0
        memberCountLabel.text = "\(currentCount) of \(maxCount) members"
        
        // Set created date
        let dateFormatter = DateFormatter()
        dateFormatter.dateStyle = .medium
        createdDateLabel.text = dateFormatter.string(from: team.createdAt)
        
        // Set max members
        maxMembersLabel.text = "\(maxCount)"
        
        // Reload table
        membersTableView.reloadData()
        
        // Make layout dynamic — table grows with member count
        updateDynamicLayout()
    }
    
    private func loadMembers() {
        members.removeAll()
        
        guard let team = team else { return }
        
        // Get all team members for this team
        let teamMembers = TeamMemberDataModel.shared.getMembers(forTeam: team.id)
        
        // Cross-reference with User model
        for teamMember in teamMembers {
            if let user = UserDataModel.shared.getAllUsers().first(where: { $0.id == teamMember.userId }) {
                members.append((user: user, role: teamMember.role))
            }
        }
        
        // Sort: leader first, then by name
        members.sort { member1, member2 in
            if member1.role == .leader && member2.role != .leader {
                return true
            } else if member1.role != .leader && member2.role == .leader {
                return false
            } else {
                return member1.user.fullName < member2.user.fullName
            }
        }
    }
    
    private func loadTeamLogo() {
        guard let team = team else { return }
        
        let initialsPlaceholder = makeInitialsImage(for: team.name)
        
        if let icon = team.teamIcon, !icon.isEmpty {
            if icon.hasPrefix("http") {
                teamLogoImageView.loadImage(from: icon, placeholder: initialsPlaceholder, placeholderTintColor: nil)
            } else {
                let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
                let fullPath = documentsPath.appendingPathComponent(icon).path
                teamLogoImageView.loadImage(from: fullPath, placeholder: initialsPlaceholder, placeholderTintColor: nil)
            }
            teamLogoImageView.contentMode = .scaleAspectFill
        } else {
            teamLogoImageView.image = initialsPlaceholder
            teamLogoImageView.tintColor = nil
            teamLogoImageView.contentMode = .scaleAspectFill
        }
    }
    
    private func makeInitialsImage(for name: String) -> UIImage {
        let initials = name.components(separatedBy: " ")
            .prefix(2)
            .compactMap { $0.first }
            .map { String($0).uppercased() }
            .joined()
        
        let colors: [UIColor] = [
            UIColor(red: 0.33, green: 0.38, blue: 0.96, alpha: 1.0),
            UIColor(red: 0.55, green: 0.38, blue: 0.96, alpha: 1.0),
            UIColor(red: 0.30, green: 0.69, blue: 0.31, alpha: 1.0),
            UIColor(red: 1.0,  green: 0.60, blue: 0.0,  alpha: 1.0),
            UIColor(red: 0.20, green: 0.60, blue: 0.86, alpha: 1.0),
        ]
        let bgColor = colors[abs(name.hashValue) % colors.count]
        
        let size = CGSize(width: 80, height: 80)
        return UIGraphicsImageRenderer(size: size).image { ctx in
            bgColor.setFill()
            ctx.fill(CGRect(origin: .zero, size: size))
            let attrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 28, weight: .semibold),
                .foregroundColor: UIColor.white
            ]
            let str = initials as NSString
            let strSize = str.size(withAttributes: attrs)
            str.draw(
                at: CGPoint(
                    x: (size.width - strSize.width) / 2,
                    y: (size.height - strSize.height) / 2
                ),
                withAttributes: attrs
            )
        }
    }
    
    private func updateAddMemberButtonVisibility() {
        guard !isOrganizerView else {
            addMemberButton.isHidden = true
            return
        }
        guard let team = team,
              let currentUser = UserDataModel.shared.getCurrentUser() else {
            addMemberButton.isHidden = true
            return
        }

        // Only show the button if the current user is the team leader
        addMemberButton.isHidden = (team.leaderId != currentUser.id)
    }
    
    private func updateViewJoinRequestsButtonVisibility() {
        guard !isOrganizerView else {
            viewJoinRequestsButton.isHidden = true
            return
        }
        guard let team = team,
              let currentUser = UserDataModel.shared.getCurrentUser() else {
            viewJoinRequestsButton.isHidden = true
            return
        }

        // Only show if user is team leader and there are pending requests
        let isLeader = (team.leaderId == currentUser.id)
        if isLeader {
            let pendingRequests = TeamJoinRequestDataModel.shared.getRequests(forTeam: team.id)
                .filter { $0.status == .pending }
            viewJoinRequestsButton.isHidden = pendingRequests.isEmpty
        } else {
            viewJoinRequestsButton.isHidden = true
        }
        // Recalculate layout whenever visibility changes
        updateDynamicLayout()
    }
    
    // MARK: - Dynamic Layout
    
    /// Finds and caches the two constraints we need to update at runtime.
    /// This avoids storyboard IBOutlet connections to NSLayoutConstraint
    /// which can cause CompileStoryboard failures.
    private func findDynamicConstraints() {
        // Members table height constraint lives on the table itself
        membersTableHeightConstraint = membersTableView.constraints.first {
            $0.firstAttribute == .height && $0.secondItem == nil
        }
        
        // "Team Information" top constraint lives on the content view (superview of the button)
        // It anchors team-info-header-lbl.top to view-join-requests-btn.bottom
        teamInfoHeaderTopConstraint = viewJoinRequestsButton.superview?.constraints.first {
            ($0.secondItem as? UIView) == viewJoinRequestsButton &&
            $0.secondAttribute == .bottom
        }
    }
    
    /// Resizes the members table to fit its rows and snaps the "Team Information"
    /// header directly below the table when the join-requests button is hidden,
    /// removing all the dead whitespace seen in the screenshot.
    private func updateDynamicLayout() {
        // 1. Resize members table to exact content height
        let rowHeight: CGFloat = 70
        let tableHeight = CGFloat(members.count) * rowHeight
        membersTableHeightConstraint?.constant = tableHeight
        
        // 2. Anchor "Team Information" header: skip join-requests button when hidden
        guard let topConstraint = teamInfoHeaderTopConstraint else { return }
        
        // Remove the existing top constraint and recreate it targeting the right view
        topConstraint.isActive = false
        
        let anchorView: UIView = (viewJoinRequestsButton?.isHidden == false)
            ? viewJoinRequestsButton
            : membersTableView
        let newConstraint = NSLayoutConstraint(
            item: topConstraint.firstItem as Any,
            attribute: topConstraint.firstAttribute,
            relatedBy: .equal,
            toItem: anchorView,
            attribute: .bottom,
            multiplier: 1.0,
            constant: 20
        )
        newConstraint.isActive = true
        teamInfoHeaderTopConstraint = newConstraint
        
        // 3. Force layout pass so the scroll view content size updates correctly
        view.layoutIfNeeded()
    }
    
    // MARK: - Actions
    @IBAction func viewHackathonButtonTapped(_ sender: UIButton) {
        performSegue(withIdentifier: "ShowHackathonDetailsFromTeam", sender: nil)
    }
    
    @IBAction func addMemberButtonTapped(_ sender: UIButton) {
        let storyboard = UIStoryboard(name: "Teams", bundle: nil)
        if let inviteVC = storyboard.instantiateViewController(withIdentifier: "InviteMemberViewController") as? InviteMemberViewController {
            inviteVC.team = team
            
            // Refresh team data when invite is sent
            inviteVC.onInviteSent = { [weak self] in
                self?.loadTeamData()
            }
            
            present(inviteVC, animated: true)
        }
    }
    
    @IBAction func viewJoinRequestsButtonTapped(_ sender: UIButton) {
        performSegue(withIdentifier: "ShowReviewApplicants", sender: team)
    }
    
    @IBAction func leaveTeamButtonTapped(_ sender: UIButton) {
        guard let team = team,
              let currentUser = UserDataModel.shared.getCurrentUser() else {
            return
        }
        
        let isLeader = (team.leaderId == currentUser.id)
        
        // Show confirmation alert
        let alert = UIAlertController(
            title: "Leave Team",
            message: isLeader
                ? "You're the team leader. Leaving will delete the team for everyone. This action cannot be undone."
                : "Are you sure you want to leave this team? This action cannot be undone.",
            preferredStyle: .alert
        )
        
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        
        alert.addAction(UIAlertAction(title: "Leave Team", style: .destructive) { [weak self] _ in
            self?.leaveTeam()
        })
        
        present(alert, animated: true)
    }
    
    private func leaveTeam() {
        guard var team = team,
              let currentUser = UserDataModel.shared.getCurrentUser() else {
            return
        }
        
        let isLeader = (team.leaderId == currentUser.id)
        let allTeamMembers = TeamMemberDataModel.shared.getMembers(forTeam: team.id)
        let allUsers = UserDataModel.shared.getAllUsers()
        
        Task {
            do {
                if isLeader {
                    // Notify all members
                    for member in allTeamMembers where member.userId != currentUser.id {
                        if let user = allUsers.first(where: { $0.id == member.userId }) {
                            _ = NotificationDataModel.shared.createNotification(
                                username: user.username,
                                title: "Team Deleted",
                                message: "\(currentUser.fullName) (team leader) has left and deleted the team \(team.name)",
                                type: .team,
                                relatedId: team.id
                            )
                        }
                    }
                    // Delete everything from Supabase
                    try await SupabaseDataService.shared.deleteTeamMembers(teamId: team.id)
                    try await SupabaseDataService.shared.deleteTeamJoinRequests(teamId: team.id)
                    try await SupabaseDataService.shared.deleteTeam(id: team.id)
                    // Update in-memory caches
                    TeamMemberDataModel.shared.deleteMembers(forTeam: team.id)
                    TeamJoinRequestDataModel.shared.deleteRequests(forTeam: team.id)
                    _ = TeamDataModel.shared.deleteTeam(by: team.id)
                } else {
                    // Notify other members
                    for member in allTeamMembers where member.userId != currentUser.id {
                        if let user = allUsers.first(where: { $0.id == member.userId }) {
                            _ = NotificationDataModel.shared.createNotification(
                                username: user.username,
                                title: "Member Left Team",
                                message: "\(currentUser.fullName) has left the team \(team.name)",
                                type: .team,
                                relatedId: team.id
                            )
                        }
                    }
                    // Delete this member's row from Supabase
                    let teamMembers = TeamMemberDataModel.shared.getMembers(forTeam: team.id)
                    if let memberToRemove = teamMembers.first(where: { $0.userId == currentUser.id }) {
                        try await SupabaseDataService.shared.deleteTeamMember(id: memberToRemove.id)
                        _ = TeamMemberDataModel.shared.deleteTeamMember(by: memberToRemove.id)
                    }
                    // Remove from memberIds and persist team update
                    team.memberIds.removeAll(where: { $0 == currentUser.id })
                    try await TeamDataModel.shared.updateTeamInSupabase(team)
                    // If no members left, delete the team too
                    let remaining = TeamMemberDataModel.shared.getMembers(forTeam: team.id)
                    if remaining.isEmpty {
                        try await SupabaseDataService.shared.deleteTeamJoinRequests(teamId: team.id)
                        try await SupabaseDataService.shared.deleteTeam(id: team.id)
                        TeamJoinRequestDataModel.shared.deleteRequests(forTeam: team.id)
                        _ = TeamDataModel.shared.deleteTeam(by: team.id)
                    }
                }
                await MainActor.run {
                    // Use the callback to let the parent tab reload instead of popping nav
                    onTeamLeft?()
                }
            } catch {
                await MainActor.run {
                    let alert = UIAlertController(
                        title: "Error",
                        message: error.localizedDescription,
                        preferredStyle: .alert
                    )
                    alert.addAction(UIAlertAction(title: "OK", style: .default))
                    present(alert, animated: true)
                }
            }
        }
    }
    
    // MARK: - Navigation
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if segue.identifier == "ShowHackathonDetailsFromTeam" {
            if let destination = segue.destination as? HackathonDetailsViewController {
                destination.hackathon = hackathon
            }
        } else if segue.identifier == "ShowReviewApplicants" {
            if let destination = segue.destination as? ReviewApplicantsViewController {
                destination.team = sender as? Team
            }
        }
    }
}

// MARK: - UITableViewDataSource
extension ViewTeamInTeamsViewController: UITableViewDataSource {
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return members.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "MemberCell", for: indexPath) as! MemberTableViewCell
        
        let member = members[indexPath.row]
        cell.configure(with: member.user, role: member.role)
        
        return cell
    }
}

// MARK: - UITableViewDelegate
extension ViewTeamInTeamsViewController: UITableViewDelegate {
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
    }
}

//
//  FindTeammatesViewController.swift
//  HackMate
//
//  Created by HackMate on 2026.
//

import UIKit
import XLPagerTabStrip

// MARK: - Teammate Card Cell

final class TeammateCardCell: UITableViewCell {
    
    // MARK: - UI Elements
    private let avatarView = UIView()
    private let initialsLabel = UILabel()
    private let nameLabel = UILabel()
    private let usernameLabel = UILabel()
    private let bioLabel = UILabel()
    private let skillsStack = UIStackView()
    private let inviteButton = UIButton(type: .system)
    private let separatorView = UIView()
    
    var onInviteTapped: (() -> Void)?
    
    // MARK: - Init
    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        setupUI()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupUI()
    }
    
    // MARK: - Setup
    private func setupUI() {
        backgroundColor = .clear
        selectionStyle = .none
        
        let card = UIView()
        card.backgroundColor = UIColor(red: 0.102, green: 0.106, blue: 0.188, alpha: 1.0)
        card.layer.cornerRadius = 16
        card.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(card)
        
        // Avatar circle
        avatarView.layer.cornerRadius = 24
        avatarView.clipsToBounds = true
        avatarView.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(avatarView)
        
        initialsLabel.font = .systemFont(ofSize: 18, weight: .semibold)
        initialsLabel.textColor = .white
        initialsLabel.textAlignment = .center
        initialsLabel.translatesAutoresizingMaskIntoConstraints = false
        avatarView.addSubview(initialsLabel)
        
        // Name + username stack
        let nameStack = UIStackView()
        nameStack.axis = .vertical
        nameStack.spacing = 2
        nameStack.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(nameStack)
        
        nameLabel.font = .systemFont(ofSize: 16, weight: .semibold)
        nameLabel.textColor = .white
        nameLabel.numberOfLines = 1
        nameStack.addArrangedSubview(nameLabel)
        
        usernameLabel.font = .systemFont(ofSize: 13)
        usernameLabel.textColor = UIColor(white: 0.55, alpha: 1.0)
        nameStack.addArrangedSubview(usernameLabel)
        
        // Bio
        bioLabel.font = .systemFont(ofSize: 13)
        bioLabel.textColor = UIColor(white: 0.7, alpha: 1.0)
        bioLabel.numberOfLines = 2
        bioLabel.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(bioLabel)
        
        // Skills horizontal stack
        skillsStack.axis = .horizontal
        skillsStack.spacing = 6
        skillsStack.alignment = .center
        skillsStack.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(skillsStack)
        
        // Invite button
        inviteButton.setTitle("Invite", for: .normal)
        inviteButton.setTitleColor(.white, for: .normal)
        inviteButton.titleLabel?.font = .systemFont(ofSize: 14, weight: .semibold)
        inviteButton.backgroundColor = UIColor(red: 0.33, green: 0.38, blue: 0.96, alpha: 1.0)
        inviteButton.layer.cornerRadius = 16
        inviteButton.contentEdgeInsets = UIEdgeInsets(top: 6, left: 20, bottom: 6, right: 20)
        inviteButton.translatesAutoresizingMaskIntoConstraints = false
        inviteButton.addTarget(self, action: #selector(inviteTapped), for: .touchUpInside)
        card.addSubview(inviteButton)
        
        // Separator
        separatorView.backgroundColor = UIColor(white: 1.0, alpha: 0.06)
        separatorView.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(separatorView)
        
        NSLayoutConstraint.activate([
            card.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 6),
            card.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -6),
            card.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            card.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            
            avatarView.topAnchor.constraint(equalTo: card.topAnchor, constant: 16),
            avatarView.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 16),
            avatarView.widthAnchor.constraint(equalToConstant: 48),
            avatarView.heightAnchor.constraint(equalToConstant: 48),
            
            initialsLabel.centerXAnchor.constraint(equalTo: avatarView.centerXAnchor),
            initialsLabel.centerYAnchor.constraint(equalTo: avatarView.centerYAnchor),
            
            nameStack.leadingAnchor.constraint(equalTo: avatarView.trailingAnchor, constant: 12),
            nameStack.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -16),
            nameStack.centerYAnchor.constraint(equalTo: avatarView.centerYAnchor),
            
            bioLabel.topAnchor.constraint(equalTo: avatarView.bottomAnchor, constant: 10),
            bioLabel.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 16),
            bioLabel.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -16),
            
            skillsStack.topAnchor.constraint(equalTo: bioLabel.bottomAnchor, constant: 10),
            skillsStack.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 16),
            skillsStack.trailingAnchor.constraint(lessThanOrEqualTo: card.trailingAnchor, constant: -16),
            
            inviteButton.topAnchor.constraint(equalTo: skillsStack.bottomAnchor, constant: 12),
            inviteButton.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -16),
            inviteButton.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -16),
            inviteButton.heightAnchor.constraint(equalToConstant: 32),
        ])
    }
    
    // MARK: - Configure
    func configure(with user: User, showInviteButton: Bool) {
        nameLabel.text = user.fullName
        usernameLabel.text = "@\(user.username)"
        bioLabel.text = user.bio.flatMap { $0.isEmpty ? nil : $0 } ?? "No bio provided."
        
        // Avatar color derived from name
        avatarView.backgroundColor = avatarColor(for: user.fullName)
        initialsLabel.text = initials(from: user.fullName)
        
        // Skills chips (up to 4)
        skillsStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        let displaySkills = Array(user.skills?.prefix(4) ?? [])
        for skill in displaySkills {
            skillsStack.addArrangedSubview(makeSkillChip(skill))
        }
        if displaySkills.isEmpty {
            let chip = makeSkillChip("No skills listed")
            chip.alpha = 0.5
            skillsStack.addArrangedSubview(chip)
        }
        
        inviteButton.isHidden = !showInviteButton
    }
    
    private func makeSkillChip(_ text: String) -> UIView {
        let container = UIView()
        container.backgroundColor = UIColor(red: 0.33, green: 0.38, blue: 0.96, alpha: 0.15)
        container.layer.cornerRadius = 10
        container.clipsToBounds = true
        container.translatesAutoresizingMaskIntoConstraints = false
        
        let label = UILabel()
        label.text = text
        label.font = .systemFont(ofSize: 11, weight: .medium)
        label.textColor = UIColor(red: 0.33, green: 0.38, blue: 0.96, alpha: 1.0)
        label.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(label)
        
        NSLayoutConstraint.activate([
            label.topAnchor.constraint(equalTo: container.topAnchor, constant: 4),
            label.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -4),
            label.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 8),
            label.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -8),
        ])
        
        return container
    }
    
    private func initials(from name: String) -> String {
        name.components(separatedBy: " ")
            .prefix(2)
            .compactMap { $0.first }
            .map { String($0).uppercased() }
            .joined()
    }
    
    private func avatarColor(for name: String) -> UIColor {
        let colors: [UIColor] = [
            UIColor(red: 0.33, green: 0.38, blue: 0.96, alpha: 1.0),
            UIColor(red: 0.55, green: 0.38, blue: 0.96, alpha: 1.0),
            UIColor(red: 0.96, green: 0.26, blue: 0.21, alpha: 1.0),
            UIColor(red: 0.30, green: 0.69, blue: 0.31, alpha: 1.0),
            UIColor(red: 1.0, green: 0.60, blue: 0.0, alpha: 1.0),
            UIColor(red: 0.20, green: 0.60, blue: 0.86, alpha: 1.0),
        ]
        return colors[abs(name.hashValue) % colors.count]
    }
    
    @objc private func inviteTapped() {
        onInviteTapped?()
    }
}

// MARK: - FindTeammatesViewController

final class FindTeammatesViewController: UIViewController, IndicatorInfoProvider {
    
    // MARK: - Properties
    private let hackathon: Hackathon
    
    private var allCandidates: [(user: User, score: Int)] = []
    private var displayedCandidates: [(user: User, score: Int)] = []
    private var searchQuery = ""
    
    // MARK: - UI Elements
    private let tableView = UITableView()
    private let emptyStateLabel = UILabel()
    private let searchBar = UISearchBar()
    
    // MARK: - Init
    init(hackathon: Hackathon) {
        self.hackathon = hackathon
        super.init(nibName: nil, bundle: nil)
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported for FindTeammatesViewController")
    }
    
    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(red: 0.06, green: 0.07, blue: 0.11, alpha: 1.0)
        
        // Add close button if presented modally
        if navigationController != nil && (presentingViewController != nil || navigationController?.presentingViewController != nil) {
            let closeButton = UIBarButtonItem(barButtonSystemItem: .close, target: self, action: #selector(dismissSheet))
            navigationItem.rightBarButtonItem = closeButton
            navigationItem.title = "Find Teammates"
            
            // Adjust navigation bar appearance for the modal
            let appearance = UINavigationBarAppearance()
            appearance.configureWithTransparentBackground()
            appearance.titleTextAttributes = [.foregroundColor: UIColor.white]
            navigationController?.navigationBar.standardAppearance = appearance
            navigationController?.navigationBar.scrollEdgeAppearance = appearance
            navigationController?.navigationBar.compactAppearance = appearance
            navigationController?.navigationBar.tintColor = .white
        }
        
        setupUI()
        loadCandidates()
    }
    
    @objc private func dismissSheet() {
        dismiss(animated: true, completion: nil)
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        // Reload in case invites were sent or team membership changed
        loadCandidates()
    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let height = displayedCandidates.isEmpty ? 200 : tableView.contentSize.height + 100
        NotificationCenter.default.post(
            name: .hackathonTabContentHeightDidChange,
            object: nil,
            userInfo: ["height": height, "viewController": self]
        )
    }
    
    // MARK: - Setup
    private func setupUI() {
        // Search bar
        searchBar.placeholder = "Search by name or skill..."
        searchBar.searchBarStyle = .minimal
        searchBar.tintColor = UIColor(red: 0.33, green: 0.38, blue: 0.96, alpha: 1.0)
        searchBar.barTintColor = .clear
        searchBar.backgroundColor = .clear
        searchBar.delegate = self
        if let textField = searchBar.value(forKey: "searchField") as? UITextField {
            textField.textColor = .white
            textField.backgroundColor = UIColor(white: 1.0, alpha: 0.07)
            textField.attributedPlaceholder = NSAttributedString(
                string: "Search by name or skill...",
                attributes: [.foregroundColor: UIColor(white: 0.5, alpha: 1.0)]
            )
            if let leftView = textField.leftView as? UIImageView {
                leftView.tintColor = UIColor(white: 0.5, alpha: 1.0)
            }
        }
        searchBar.sizeToFit()
        
        // TableView
        tableView.translatesAutoresizingMaskIntoConstraints = false
        tableView.backgroundColor = .clear
        tableView.separatorStyle = .none
        tableView.isScrollEnabled = true
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 160
        tableView.delegate = self
        tableView.dataSource = self
        tableView.register(TeammateCardCell.self, forCellReuseIdentifier: "TeammateCardCell")
        tableView.keyboardDismissMode = .onDrag
        if #available(iOS 15.0, *) { tableView.sectionHeaderTopPadding = 0 }
        
        // Set search bar as header
        tableView.tableHeaderView = searchBar
        
        view.addSubview(tableView)
        
        // Empty state
        emptyStateLabel.text = "No available teammates found."
        emptyStateLabel.textColor = UIColor(white: 0.5, alpha: 1.0)
        emptyStateLabel.font = .systemFont(ofSize: 15)
        emptyStateLabel.textAlignment = .center
        emptyStateLabel.numberOfLines = 0
        emptyStateLabel.isHidden = true
        emptyStateLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(emptyStateLabel)
        
        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.topAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor),
            
            emptyStateLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            emptyStateLabel.centerYAnchor.constraint(equalTo: view.centerYAnchor)
        ])
    }
    
    // MARK: - Data Loading
    private func loadCandidates() {
        Task {
            // Fetch fresh user and team membership data
            try? await UserDataModel.shared.fetchUsersFromSupabase()
            try? await TeamDataModel.shared.fetchTeamsFromSupabase()
            try? await TeamMemberDataModel.shared.fetchTeamMembersFromSupabase()
            
            await MainActor.run {
                buildCandidates()
            }
        }
    }
    
    private func buildCandidates() {
        guard let currentUser = UserDataModel.shared.getCurrentUser() else { return }
        
        // Collect all user IDs already in a team for this hackathon
        let teamsForHackathon = TeamDataModel.shared.getTeams(forHackathon: hackathon.id)
        var usersInTeams = Set<UUID>()
        for team in teamsForHackathon {
            let members = TeamMemberDataModel.shared.getMembers(forTeam: team.id)
            members.forEach { usersInTeams.insert($0.userId) }
            team.memberIds.forEach { usersInTeams.insert($0) }
        }
        
        let currentUserSkills = Set((currentUser.skills ?? []).map { $0.lowercased() })
        
        allCandidates = UserDataModel.shared.getAllUsers()
            .filter { $0.id != currentUser.id && !usersInTeams.contains($0.id) }
            .map { user -> (User, Int) in
                let candidateSkills = Set((user.skills ?? []).map { $0.lowercased() })
                let overlap = currentUserSkills.intersection(candidateSkills).count
                let total = currentUserSkills.union(candidateSkills).count
                let score = total > 0 ? Int(Double(overlap) / Double(total) * 100) : 0
                return (user, score)
            }
            .sorted { $0.1 > $1.1 }
        
        applySearch()
    }
    
    private func applySearch() {
        let query = searchQuery.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        if query.isEmpty {
            displayedCandidates = allCandidates
        } else {
            displayedCandidates = allCandidates.filter { (user, _) in
                let nameMatch = user.fullName.lowercased().contains(query)
                let usernameMatch = user.username.lowercased().contains(query)
                let skillMatch = user.skills?.contains { $0.lowercased().contains(query) } ?? false
                let bioMatch = user.bio?.lowercased().contains(query) ?? false
                return nameMatch || usernameMatch || skillMatch || bioMatch
            }
        }
        
        emptyStateLabel.isHidden = !displayedCandidates.isEmpty
        tableView.isHidden = displayedCandidates.isEmpty
        tableView.reloadData()
    }
    
    // MARK: - IndicatorInfoProvider
    func indicatorInfo(for pagerTabStripController: PagerTabStripViewController) -> IndicatorInfo {
        return IndicatorInfo(title: "Teammates")
    }
    
    // MARK: - Invite Flow
    private func sendInvite(to user: User) {
        guard let currentUser = UserDataModel.shared.getCurrentUser() else { return }
        
        // Find the current user's team for this hackathon
        guard let myTeam = TeamDataModel.shared.currentUserTeam(for: hackathon.id) else {
            showAlert(title: "No Team Found",
                      message: "You need to have a team for this hackathon to invite teammates.")
            return
        }
        
        // Must be the leader to invite
        guard myTeam.leaderId == currentUser.id else {
            showAlert(title: "Not Team Leader",
                      message: "Only the team leader can send invitations.")
            return
        }
        
        // Check team capacity
        let hackathonTeamSize = hackathon.teamSize
        if myTeam.memberIds.count >= hackathonTeamSize {
            showAlert(title: "Team Full",
                      message: "Your team is already at maximum capacity (\(hackathonTeamSize) members).")
            return
        }
        
        // Check for duplicate pending invite
        let pending = TeamJoinRequestDataModel.shared.getPendingRequests(forTeam: myTeam.id)
        if pending.contains(where: { $0.userId == user.id }) {
            showAlert(title: "Already Invited",
                      message: "\(user.fullName) already has a pending invitation.")
            return
        }
        
        // Confirm before sending
        let alert = UIAlertController(
            title: "Invite \(user.fullName)?",
            message: "Send a team invitation to @\(user.username) to join \(myTeam.name)?",
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Send Invite", style: .default) { [weak self] _ in
            self?.dispatchInvite(to: user, team: myTeam)
        })
        present(alert, animated: true)
    }
    
    private func dispatchInvite(to user: User, team: Team) {
        _ = TeamJoinRequestDataModel.shared.createJoinRequest(teamId: team.id, userId: user.id)
        
        _ = NotificationDataModel.shared.createNotification(
            username: user.username,
            title: "Team Invitation",
            message: "You've been invited to join \(team.name) for \(hackathon.name)",
            type: .team,
            relatedId: team.id
        )
        
        let success = UIAlertController(
            title: "Invitation Sent!",
            message: "\(user.fullName) will be notified about your invitation.",
            preferredStyle: .alert
        )
        success.addAction(UIAlertAction(title: "OK", style: .default) { [weak self] _ in
            // Remove from the displayed list so the same user can't be invited twice
            self?.allCandidates.removeAll { $0.user.id == user.id }
            self?.applySearch()
        })
        present(success, animated: true)
    }
    
    private func showAlert(title: String, message: String) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
}

// MARK: - UITableViewDataSource & Delegate
extension FindTeammatesViewController: UITableViewDataSource, UITableViewDelegate {
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return displayedCandidates.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(
            withIdentifier: "TeammateCardCell", for: indexPath
        ) as? TeammateCardCell else {
            return UITableViewCell()
        }
        
        let (user, score) = displayedCandidates[indexPath.row]
        
        // Only show invite button if the current user is a leader of a team in this hackathon
        let currentUser = UserDataModel.shared.getCurrentUser()
        let myTeam = TeamDataModel.shared.currentUserTeam(for: hackathon.id)
        let isLeader = myTeam?.leaderId == currentUser?.id
        
        cell.configure(with: user, showInviteButton: isLeader)
        cell.onInviteTapped = { [weak self] in
            self?.sendInvite(to: user)
        }
        
        return cell
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
    }
}

// MARK: - UISearchBarDelegate
extension FindTeammatesViewController: UISearchBarDelegate {
    func searchBar(_ searchBar: UISearchBar, textDidChange searchText: String) {
        searchQuery = searchText
        applySearch()
    }
    
    func searchBarSearchButtonClicked(_ searchBar: UISearchBar) {
        searchBar.resignFirstResponder()
    }
    
    func searchBarCancelButtonClicked(_ searchBar: UISearchBar) {
        searchQuery = ""
        searchBar.text = ""
        searchBar.resignFirstResponder()
        applySearch()
    }
}

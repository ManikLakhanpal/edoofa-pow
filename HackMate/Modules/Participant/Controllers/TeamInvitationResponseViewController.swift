//
//  TeamInvitationResponseViewController.swift
//  HackMate
//
//  Fully programmatic redesign — fixes layout issues and improves UI/UX.
//

import UIKit

class TeamInvitationResponseViewController: UIViewController {

    // MARK: - IBOutlets (kept for storyboard compatibility)
    @IBOutlet weak var scrollView: UIScrollView!
    @IBOutlet weak var contentView: UIView!
    @IBOutlet weak var closeButton: UIButton!
    @IBOutlet weak var titleHeaderLabel: UILabel!
    @IBOutlet weak var teamNameLabel: UILabel!
    @IBOutlet weak var hackathonNameLabel: UILabel!
    @IBOutlet weak var memberCountLabel: UILabel!
    @IBOutlet weak var membersHeaderLabel: UILabel!
    @IBOutlet weak var membersTableView: UITableView!
    @IBOutlet weak var membersTableHeightConstraint: NSLayoutConstraint!
    @IBOutlet weak var teamInfoHeaderLabel: UILabel!
    @IBOutlet weak var infoContainerView: UIView!
    @IBOutlet weak var createdOnLabel: UILabel!
    @IBOutlet weak var createdDateLabel: UILabel!
    @IBOutlet weak var separatorLine: UIView!
    @IBOutlet weak var maxMembersLabelText: UILabel!
    @IBOutlet weak var maxMembersValueLabel: UILabel!
    @IBOutlet weak var acceptButton: UIButton!
    @IBOutlet weak var declineButton: UIButton!

    // MARK: - Properties
    var team: Team?
    var hackathon: Hackathon?
    var notification: AppNotification?
    var joinRequest: TeamJoinRequest?
    var onResponse: (() -> Void)?

    private var members: [(user: User, role: TeamMember.TeamRole)] = []

    // MARK: - UI Components (programmatic)
    private let bgColor      = UIColor(red: 0.071, green: 0.071, blue: 0.129, alpha: 1)
    private let cardColor    = UIColor(red: 0.103, green: 0.110, blue: 0.194, alpha: 1)
    private let accentColor  = UIColor(red: 0.33,  green: 0.384, blue: 0.965, alpha: 1)
    private let subtitleColor = UIColor(red: 0.60, green: 0.60, blue: 0.60, alpha: 1)

    private lazy var mainScrollView: UIScrollView = {
        let sv = UIScrollView()
        sv.translatesAutoresizingMaskIntoConstraints = false
        sv.showsVerticalScrollIndicator = false
        return sv
    }()

    private lazy var stack: UIStackView = {
        let sv = UIStackView()
        sv.translatesAutoresizingMaskIntoConstraints = false
        sv.axis = .vertical
        sv.spacing = 20
        sv.alignment = .fill
        return sv
    }()

    // Hero / header card
    private lazy var heroCard: UIView = makeCard()

    private lazy var teamLogoView: UIView = {
        let v = UIView()
        v.translatesAutoresizingMaskIntoConstraints = false
        v.layer.cornerRadius = 36
        v.clipsToBounds = true
        return v
    }()

    private lazy var teamInitialsLabel: UILabel = {
        let l = UILabel()
        l.translatesAutoresizingMaskIntoConstraints = false
        l.textAlignment = .center
        l.font = UIFont.systemFont(ofSize: 26, weight: .bold)
        l.textColor = .white
        return l
    }()

    private lazy var teamNameLbl: UILabel = {
        let l = UILabel()
        l.translatesAutoresizingMaskIntoConstraints = false
        l.font = UIFont.systemFont(ofSize: 24, weight: .bold)
        l.textColor = .white
        l.textAlignment = .center
        l.numberOfLines = 2
        return l
    }()

    private lazy var hackathonLbl: UILabel = makeSubtitleLabel()
    private lazy var memberCountLbl: UILabel = makeSubtitleLabel()

    // Members section
    private lazy var membersCard: UIView = makeCard()
    private lazy var membersSectionHeader: UILabel = makeSectionHeader("Team Members")
    private lazy var memberRows = UIStackView()

    // Info section
    private lazy var infoCard: UIView = makeCard()
    private lazy var infoSectionHeader: UILabel = makeSectionHeader("Team Information")
    private lazy var createdRow: UIView = makeInfoRow(left: "Created On", rightTag: "createdDate")
    private lazy var maxMembersRow: UIView = makeInfoRow(left: "Max Members", rightTag: "maxMembers")

    // Buttons
    private lazy var acceptBtn: UIButton = {
        var cfg = UIButton.Configuration.filled()
        cfg.title = "Accept Invitation"
        cfg.baseForegroundColor = .white
        cfg.baseBackgroundColor = accentColor
        cfg.cornerStyle = .large
        cfg.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { attrs in
            var a = attrs; a.font = UIFont.systemFont(ofSize: 17, weight: .semibold); return a
        }
        let b = UIButton(configuration: cfg)
        b.translatesAutoresizingMaskIntoConstraints = false
        b.addTarget(self, action: #selector(acceptTapped), for: .touchUpInside)
        b.heightAnchor.constraint(equalToConstant: 54).isActive = true
        return b
    }()

    private lazy var declineBtn: UIButton = {
        var cfg = UIButton.Configuration.filled()
        cfg.title = "Decline"
        cfg.baseForegroundColor = .white
        cfg.baseBackgroundColor = UIColor(red: 0.85, green: 0.15, blue: 0.12, alpha: 1)
        cfg.cornerStyle = .large
        cfg.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { attrs in
            var a = attrs; a.font = UIFont.systemFont(ofSize: 17, weight: .semibold); return a
        }
        let b = UIButton(configuration: cfg)
        b.translatesAutoresizingMaskIntoConstraints = false
        b.addTarget(self, action: #selector(declineTapped), for: .touchUpInside)
        b.heightAnchor.constraint(equalToConstant: 54).isActive = true
        return b
    }()

    // Stored label refs for info rows
    private var createdDateRight: UILabel?
    private var maxMembersRight: UILabel?

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        // Hide ALL storyboard-placed subviews before we build the programmatic UI
        view.subviews.forEach { $0.isHidden = true }
        view.backgroundColor = bgColor
        buildUI()
        loadTeamData()
    }

    // MARK: - UI Construction

    private func buildUI() {
        view.backgroundColor = bgColor

        // Nav bar appearance (only affects navigation-controller context)
        navigationController?.navigationBar.prefersLargeTitles = false
        let appearance = UINavigationBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = bgColor
        appearance.titleTextAttributes = [.foregroundColor: UIColor.white]
        navigationController?.navigationBar.standardAppearance = appearance
        navigationController?.navigationBar.scrollEdgeAppearance = appearance
        navigationController?.navigationBar.tintColor = .white
        navigationItem.title = "Team Invitation"

        // ── Floating close button (works in both modal & push context) ──
        let closeBtnView = UIButton(type: .system)
        closeBtnView.translatesAutoresizingMaskIntoConstraints = false
        closeBtnView.setImage(UIImage(systemName: "xmark"), for: .normal)
        closeBtnView.tintColor = .white
        closeBtnView.backgroundColor = UIColor(white: 1, alpha: 0.12)
        closeBtnView.layer.cornerRadius = 18
        closeBtnView.addTarget(self, action: #selector(closeTapped), for: .touchUpInside)
        view.addSubview(closeBtnView)
        NSLayoutConstraint.activate([
            closeBtnView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 10),
            closeBtnView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            closeBtnView.widthAnchor.constraint(equalToConstant: 36),
            closeBtnView.heightAnchor.constraint(equalToConstant: 36),
        ])

        // ── Scroll + stack (starts below the close button) ──
        view.addSubview(mainScrollView)
        mainScrollView.addSubview(stack)

        NSLayoutConstraint.activate([
            // Leave 56 pt below safe area top for the floating close button
            mainScrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 56),
            mainScrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            mainScrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            mainScrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            stack.topAnchor.constraint(equalTo: mainScrollView.topAnchor, constant: 4),
            stack.leadingAnchor.constraint(equalTo: mainScrollView.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: mainScrollView.trailingAnchor, constant: -20),
            stack.bottomAnchor.constraint(equalTo: mainScrollView.bottomAnchor, constant: -32),
            stack.widthAnchor.constraint(equalTo: mainScrollView.widthAnchor, constant: -40),
        ])

        // ── Hero card
        buildHeroCard()
        stack.addArrangedSubview(heroCard)

        // ── Members card
        buildMembersCard()
        stack.addArrangedSubview(membersCard)

        // ── Info section (header label + card)
        stack.addArrangedSubview(infoSectionHeader)
        buildInfoCard()
        stack.addArrangedSubview(infoCard)
        stack.setCustomSpacing(10, after: infoSectionHeader)

        // ── Action buttons
        stack.addArrangedSubview(acceptBtn)
        stack.addArrangedSubview(declineBtn)
        stack.setCustomSpacing(12, after: acceptBtn)
    }

    private func buildHeroCard() {
        heroCard.addSubview(teamLogoView)
        teamLogoView.addSubview(teamInitialsLabel)
        heroCard.addSubview(teamNameLbl)
        heroCard.addSubview(hackathonLbl)
        heroCard.addSubview(memberCountLbl)

        NSLayoutConstraint.activate([
            teamLogoView.topAnchor.constraint(equalTo: heroCard.topAnchor, constant: 24),
            teamLogoView.centerXAnchor.constraint(equalTo: heroCard.centerXAnchor),
            teamLogoView.widthAnchor.constraint(equalToConstant: 72),
            teamLogoView.heightAnchor.constraint(equalToConstant: 72),

            teamInitialsLabel.centerXAnchor.constraint(equalTo: teamLogoView.centerXAnchor),
            teamInitialsLabel.centerYAnchor.constraint(equalTo: teamLogoView.centerYAnchor),

            teamNameLbl.topAnchor.constraint(equalTo: teamLogoView.bottomAnchor, constant: 14),
            teamNameLbl.leadingAnchor.constraint(equalTo: heroCard.leadingAnchor, constant: 16),
            teamNameLbl.trailingAnchor.constraint(equalTo: heroCard.trailingAnchor, constant: -16),

            hackathonLbl.topAnchor.constraint(equalTo: teamNameLbl.bottomAnchor, constant: 6),
            hackathonLbl.leadingAnchor.constraint(equalTo: heroCard.leadingAnchor, constant: 16),
            hackathonLbl.trailingAnchor.constraint(equalTo: heroCard.trailingAnchor, constant: -16),

            memberCountLbl.topAnchor.constraint(equalTo: hackathonLbl.bottomAnchor, constant: 4),
            memberCountLbl.leadingAnchor.constraint(equalTo: heroCard.leadingAnchor, constant: 16),
            memberCountLbl.trailingAnchor.constraint(equalTo: heroCard.trailingAnchor, constant: -16),
            memberCountLbl.bottomAnchor.constraint(equalTo: heroCard.bottomAnchor, constant: -24),
        ])
    }

    private func buildMembersCard() {
        memberRows.translatesAutoresizingMaskIntoConstraints = false
        memberRows.axis = .vertical
        memberRows.spacing = 0

        let vstack = UIStackView(arrangedSubviews: [membersSectionHeader, memberRows])
        vstack.translatesAutoresizingMaskIntoConstraints = false
        vstack.axis = .vertical
        vstack.spacing = 12

        membersCard.addSubview(vstack)
        NSLayoutConstraint.activate([
            vstack.topAnchor.constraint(equalTo: membersCard.topAnchor, constant: 18),
            vstack.leadingAnchor.constraint(equalTo: membersCard.leadingAnchor, constant: 16),
            vstack.trailingAnchor.constraint(equalTo: membersCard.trailingAnchor, constant: -16),
            vstack.bottomAnchor.constraint(equalTo: membersCard.bottomAnchor, constant: -18),
        ])
    }

    private func buildInfoCard() {
        // Created On row
        let createdRowView = makeInfoRowView(leftText: "Created On")
        createdDateRight = createdRowView.viewWithTag(1) as? UILabel

        // Separator
        let sep = UIView()
        sep.translatesAutoresizingMaskIntoConstraints = false
        sep.backgroundColor = UIColor(white: 1, alpha: 0.08)
        sep.heightAnchor.constraint(equalToConstant: 1).isActive = true

        // Max Members row
        let maxRowView = makeInfoRowView(leftText: "Max Members")
        maxMembersRight = maxRowView.viewWithTag(1) as? UILabel

        // Info rows
        let innerStack = UIStackView(arrangedSubviews: [createdRowView, sep, maxRowView])
        innerStack.translatesAutoresizingMaskIntoConstraints = false
        innerStack.axis = .vertical
        innerStack.spacing = 0

        // Section header lives in the main stack above infoCard
        infoCard.addSubview(innerStack)
        NSLayoutConstraint.activate([
            innerStack.topAnchor.constraint(equalTo: infoCard.topAnchor, constant: 4),
            innerStack.leadingAnchor.constraint(equalTo: infoCard.leadingAnchor, constant: 16),
            innerStack.trailingAnchor.constraint(equalTo: infoCard.trailingAnchor, constant: -16),
            innerStack.bottomAnchor.constraint(equalTo: infoCard.bottomAnchor, constant: -4),
        ])
    }

    // MARK: - Data Loading

    private func loadTeamData() {
        guard let team = team else { return }

        if hackathon == nil, let hackathonId = team.hackathonId {
            hackathon = HackathonDataModel.shared.getHackathon(by: hackathonId)
        }

        // Team logo initials
        let initials = team.name.components(separatedBy: " ")
            .prefix(2).compactMap { $0.first }.map { String($0).uppercased() }.joined()
        teamInitialsLabel.text = initials
        let colors: [UIColor] = [accentColor,
            UIColor(red: 0.55, green: 0.38, blue: 0.96, alpha: 1),
            UIColor(red: 0.30, green: 0.69, blue: 0.31, alpha: 1),
            UIColor(red: 0.20, green: 0.60, blue: 0.86, alpha: 1)]
        teamLogoView.backgroundColor = colors[abs(team.name.hashValue) % colors.count]

        teamNameLbl.text = team.name
        hackathonLbl.text = hackathon.map { "🏆 \($0.name)" } ?? "No hackathon assigned"

        loadMembers()

        let maxCount = hackathon?.teamSize ?? 0
        memberCountLbl.text = "\(members.count) of \(maxCount) members"

        // Dates
        let df = DateFormatter(); df.dateStyle = .medium
        createdDateRight?.text = df.string(from: team.createdAt)
        maxMembersRight?.text = "\(maxCount)"

        // Build member rows
        memberRows.arrangedSubviews.forEach { $0.removeFromSuperview() }
        for (idx, member) in members.enumerated() {
            let row = makeMemberRow(member: member, isLast: idx == members.count - 1)
            memberRows.addArrangedSubview(row)
        }
    }

    private func loadMembers() {
        members.removeAll()
        guard let team = team else { return }
        let teamMembers = TeamMemberDataModel.shared.getMembers(forTeam: team.id)
        for tm in teamMembers {
            if let user = UserDataModel.shared.getAllUsers().first(where: { $0.id == tm.userId }) {
                members.append((user: user, role: tm.role))
            }
        }
        members.sort {
            if $0.role == .leader && $1.role != .leader { return true }
            if $0.role != .leader && $1.role == .leader { return false }
            return $0.user.fullName < $1.user.fullName
        }
    }

    // MARK: - Actions

    @objc private func closeTapped() { dismiss(animated: true) }
    @IBAction func closeButtonTapped(_ sender: UIButton) { dismiss(animated: true) }

    @objc private func acceptTapped() { handleAccept() }
    @IBAction func acceptButtonTapped(_ sender: UIButton) { handleAccept() }

    @objc private func declineTapped() { handleDecline() }
    @IBAction func declineButtonTapped(_ sender: UIButton) { handleDecline() }

    private func handleAccept() {
        guard let team = team,
              let currentUser = UserDataModel.shared.getCurrentUser(),
              let joinRequest = joinRequest else {
            showAlert(title: "Error", message: "Unable to process request."); return
        }
        if let hackathon = hackathon, team.memberIds.count >= hackathon.teamSize {
            showAlert(title: "Team Full", message: "This team is already full."); return
        }

        // Disable both buttons while saving
        acceptBtn.isEnabled = false
        declineBtn.isEnabled = false

        Task {
            do {
                // 1. Accept the join request locally
                _ = TeamJoinRequestDataModel.shared.acceptRequest(id: joinRequest.id)

                // 2. Add user to team memberIds locally
                var updatedTeam = team
                if !updatedTeam.memberIds.contains(currentUser.id) {
                    updatedTeam.memberIds.append(currentUser.id)
                    TeamDataModel.shared.updateTeam(updatedTeam)
                }

                // 3. Create team member entry locally
                let newMember = TeamMemberDataModel.shared.createTeamMember(
                    teamId: team.id, userId: currentUser.id, role: .member)

                // 4. Persist BOTH to Supabase so leader's view + Teams tab see the update
                try await SupabaseDataService.shared.insertTeamMember(newMember)
                try await SupabaseDataService.shared.updateTeam(updatedTeam)

                // 5. Remove the notification
                if let notification = notification {
                    _ = NotificationDataModel.shared.deleteNotification(by: notification.id)
                }

                // 6. Notify the team leader
                if let leader = UserDataModel.shared.getAllUsers().first(where: { $0.id == team.leaderId }) {
                    _ = NotificationDataModel.shared.createNotification(
                        username: leader.username, title: "Invitation Accepted",
                        message: "\(currentUser.fullName) has joined \(team.name)", type: .team, relatedId: team.id)
                }

                await MainActor.run {
                    showSuccessAlert(message: "You've successfully joined \(team.name)!")
                }
            } catch {
                await MainActor.run {
                    acceptBtn.isEnabled = true
                    declineBtn.isEnabled = true
                    showAlert(title: "Error", message: "Could not save: \(error.localizedDescription)")
                }
            }
        }
    }

    private func handleDecline() {
        guard let team = team,
              let currentUser = UserDataModel.shared.getCurrentUser(),
              let joinRequest = joinRequest else {
            showAlert(title: "Error", message: "Unable to process request."); return
        }
        _ = TeamJoinRequestDataModel.shared.rejectRequest(id: joinRequest.id)
        if let notification = notification { _ = NotificationDataModel.shared.deleteNotification(by: notification.id) }
        if let leader = UserDataModel.shared.getAllUsers().first(where: { $0.id == team.leaderId }) {
            _ = NotificationDataModel.shared.createNotification(
                username: leader.username, title: "Invitation Declined",
                message: "\(currentUser.fullName) declined the invitation to \(team.name)", type: .team, relatedId: team.id)
        }
        showDeclineConfirmation()
    }

    // MARK: - Alerts

    private func showAlert(title: String, message: String) {
        let a = UIAlertController(title: title, message: message, preferredStyle: .alert)
        a.addAction(UIAlertAction(title: "OK", style: .default))
        present(a, animated: true)
    }

    private func showSuccessAlert(message: String) {
        let a = UIAlertController(title: "🎉 Joined!", message: message, preferredStyle: .alert)
        a.addAction(UIAlertAction(title: "OK", style: .default) { [weak self] _ in
            self?.onResponse?(); self?.dismiss(animated: true)
        })
        present(a, animated: true)
    }

    private func showDeclineConfirmation() {
        let a = UIAlertController(title: "Invitation Declined", message: "You've declined the invitation.", preferredStyle: .alert)
        a.addAction(UIAlertAction(title: "OK", style: .default) { [weak self] _ in
            self?.onResponse?(); self?.dismiss(animated: true)
        })
        present(a, animated: true)
    }

    // MARK: - View Factories

    private func makeCard() -> UIView {
        let v = UIView()
        v.translatesAutoresizingMaskIntoConstraints = false
        v.backgroundColor = cardColor
        v.layer.cornerRadius = 16
        v.clipsToBounds = true
        return v
    }

    private func makeSectionHeader(_ title: String) -> UILabel {
        let l = UILabel()
        l.text = title
        l.font = UIFont.systemFont(ofSize: 18, weight: .bold)
        l.textColor = .white
        return l
    }

    private func makeSubtitleLabel() -> UILabel {
        let l = UILabel()
        l.translatesAutoresizingMaskIntoConstraints = false
        l.font = UIFont.systemFont(ofSize: 14)
        l.textColor = subtitleColor
        l.textAlignment = .center
        l.numberOfLines = 1
        return l
    }

    /// Creates a horizontal left-label / right-label row for the info card.
    private func makeInfoRowView(leftText: String) -> UIView {
        let container = UIView()
        container.translatesAutoresizingMaskIntoConstraints = false
        container.heightAnchor.constraint(equalToConstant: 52).isActive = true

        let leftLbl = UILabel()
        leftLbl.translatesAutoresizingMaskIntoConstraints = false
        leftLbl.text = leftText
        leftLbl.font = UIFont.systemFont(ofSize: 15)
        leftLbl.textColor = subtitleColor

        let rightLbl = UILabel()
        rightLbl.translatesAutoresizingMaskIntoConstraints = false
        rightLbl.font = UIFont.systemFont(ofSize: 15, weight: .medium)
        rightLbl.textColor = .white
        rightLbl.textAlignment = .right
        rightLbl.tag = 1  // used to retrieve reference

        container.addSubview(leftLbl)
        container.addSubview(rightLbl)

        NSLayoutConstraint.activate([
            leftLbl.centerYAnchor.constraint(equalTo: container.centerYAnchor),
            leftLbl.leadingAnchor.constraint(equalTo: container.leadingAnchor),

            rightLbl.centerYAnchor.constraint(equalTo: container.centerYAnchor),
            rightLbl.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            rightLbl.leadingAnchor.constraint(greaterThanOrEqualTo: leftLbl.trailingAnchor, constant: 12),
        ])

        return container
    }

    // Unused —  kept for makeInfoRow() call-site compat
    private func makeInfoRow(left: String, rightTag: String) -> UIView { makeInfoRowView(leftText: left) }

    /// Builds a polished member row with initials avatar, name, role badge.
    private func makeMemberRow(member: (user: User, role: TeamMember.TeamRole), isLast: Bool) -> UIView {
        let row = UIView()
        row.translatesAutoresizingMaskIntoConstraints = false
        row.heightAnchor.constraint(equalToConstant: 64).isActive = true

        // Avatar circle
        let avatarColors: [UIColor] = [accentColor,
            UIColor(red: 0.30, green: 0.69, blue: 0.31, alpha: 1),
            UIColor(red: 0.20, green: 0.60, blue: 0.86, alpha: 1),
            UIColor(red: 0.55, green: 0.38, blue: 0.96, alpha: 1)]
        let avatarBg = avatarColors[abs(member.user.fullName.hashValue) % avatarColors.count]

        let avatar = UIView()
        avatar.translatesAutoresizingMaskIntoConstraints = false
        avatar.backgroundColor = avatarBg
        avatar.layer.cornerRadius = 22
        avatar.clipsToBounds = true

        let initials = member.user.fullName.components(separatedBy: " ")
            .prefix(2).compactMap { $0.first }.map { String($0).uppercased() }.joined()
        let initialsLbl = UILabel()
        initialsLbl.translatesAutoresizingMaskIntoConstraints = false
        initialsLbl.text = initials
        initialsLbl.font = UIFont.systemFont(ofSize: 14, weight: .semibold)
        initialsLbl.textColor = .white
        initialsLbl.textAlignment = .center

        avatar.addSubview(initialsLbl)
        NSLayoutConstraint.activate([
            initialsLbl.centerXAnchor.constraint(equalTo: avatar.centerXAnchor),
            initialsLbl.centerYAnchor.constraint(equalTo: avatar.centerYAnchor),
        ])

        // Name + skill labels
        let nameLbl = UILabel()
        nameLbl.text = member.user.fullName
        nameLbl.font = UIFont.systemFont(ofSize: 16, weight: .semibold)
        nameLbl.textColor = .white

        let skillLbl = UILabel()
        skillLbl.text = member.user.skills?.first ?? "Team Member"
        skillLbl.font = UIFont.systemFont(ofSize: 13)
        skillLbl.textColor = subtitleColor

        let labelStack = UIStackView(arrangedSubviews: [nameLbl, skillLbl])
        labelStack.translatesAutoresizingMaskIntoConstraints = false
        labelStack.axis = .vertical
        labelStack.spacing = 2

        row.addSubview(avatar)
        row.addSubview(labelStack)

        NSLayoutConstraint.activate([
            avatar.centerYAnchor.constraint(equalTo: row.centerYAnchor),
            avatar.leadingAnchor.constraint(equalTo: row.leadingAnchor),
            avatar.widthAnchor.constraint(equalToConstant: 44),
            avatar.heightAnchor.constraint(equalToConstant: 44),

            labelStack.centerYAnchor.constraint(equalTo: row.centerYAnchor),
            labelStack.leadingAnchor.constraint(equalTo: avatar.trailingAnchor, constant: 12),
        ])

        // Role badge (only for leader)
        if member.role == .leader {
            let badge = UILabel()
            badge.translatesAutoresizingMaskIntoConstraints = false
            badge.text = "Leader"
            badge.font = UIFont.systemFont(ofSize: 12, weight: .semibold)
            badge.textColor = .white
            badge.textAlignment = .center
            badge.backgroundColor = accentColor
            badge.layer.cornerRadius = 10
            badge.clipsToBounds = true
            badge.setContentHuggingPriority(.required, for: .horizontal)

            row.addSubview(badge)
            NSLayoutConstraint.activate([
                badge.trailingAnchor.constraint(equalTo: row.trailingAnchor),
                badge.centerYAnchor.constraint(equalTo: row.centerYAnchor),
                badge.widthAnchor.constraint(greaterThanOrEqualToConstant: 60),
                badge.heightAnchor.constraint(equalToConstant: 28),
                labelStack.trailingAnchor.constraint(lessThanOrEqualTo: badge.leadingAnchor, constant: -8),
            ])

            // Left-pad badge text
            badge.layoutMargins = UIEdgeInsets(top: 0, left: 10, bottom: 0, right: 10)
        }

        // Separator (not on last row)
        if !isLast {
            let sep = UIView()
            sep.translatesAutoresizingMaskIntoConstraints = false
            sep.backgroundColor = UIColor(white: 1, alpha: 0.06)
            row.addSubview(sep)
            NSLayoutConstraint.activate([
                sep.heightAnchor.constraint(equalToConstant: 1),
                sep.leadingAnchor.constraint(equalTo: row.leadingAnchor, constant: 56),
                sep.trailingAnchor.constraint(equalTo: row.trailingAnchor),
                sep.bottomAnchor.constraint(equalTo: row.bottomAnchor),
            ])
        }

        return row
    }
}

// MARK: - UITableViewDataSource, UITableViewDelegate (kept for storyboard outlet compat)
extension TeamInvitationResponseViewController: UITableViewDataSource, UITableViewDelegate {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { members.count }
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = UITableViewCell(style: .subtitle, reuseIdentifier: "BasicMemberCell")
        cell.backgroundColor = .clear; cell.selectionStyle = .none
        let member = members[indexPath.row]
        cell.textLabel?.text = member.user.fullName
        cell.textLabel?.textColor = .white
        cell.detailTextLabel?.text = member.role == .leader ? "Leader" : (member.user.skills?.first ?? "Team Member")
        cell.detailTextLabel?.textColor = UIColor(red: 0.60, green: 0.60, blue: 0.60, alpha: 1)
        return cell
    }
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
    }
}

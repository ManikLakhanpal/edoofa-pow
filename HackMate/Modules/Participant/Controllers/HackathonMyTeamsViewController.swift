//
//  HackathonMyTeamsViewController.swift
//  HackMate
//
//  My Teams tab for hackathon details – team members list.
//

import UIKit
import XLPagerTabStrip

class HackathonMyTeamsViewController: UIViewController, IndicatorInfoProvider {

    private let hackathonId: UUID

    private let contentView = UIView()
    private let stackView = UIStackView()
    private let emptyStateLabel = UILabel()

    private var team: Team?
    private var members: [(user: User, role: TeamMember.TeamRole)] = []

    private let cardBackgroundColor = UIColor(red: 0.103, green: 0.110, blue: 0.194, alpha: 1.0)
    private let accentBlue = UIColor(red: 0.33, green: 0.38, blue: 0.96, alpha: 1.0)
    private let mutedColor = UIColor(red: 0.60, green: 0.60, blue: 0.60, alpha: 1.0)

    init(hackathonId: UUID) {
        self.hackathonId = hackathonId
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(red: 0.06, green: 0.07, blue: 0.11, alpha: 1.0)
        setupUI()
        loadTeam()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        Task {
            do {
                try await TeamMemberDataModel.shared.fetchTeamMembersFromSupabase()
                if let teamId = team?.id,
                   let freshTeam = try await SupabaseDataService.shared.fetchTeam(id: teamId) {
                    team = freshTeam
                }
            } catch {}
            await MainActor.run { loadTeam() }
        }
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let contentHeight = team != nil ? stackView.frame.maxY + 20 : 200
        NotificationCenter.default.post(
            name: .hackathonTabContentHeightDidChange,
            object: nil,
            userInfo: ["height": contentHeight, "viewController": self]
        )
    }

    private func setupUI() {
        view.addSubview(contentView)
        contentView.addSubview(stackView)
        view.addSubview(emptyStateLabel)

        contentView.translatesAutoresizingMaskIntoConstraints = false
        stackView.translatesAutoresizingMaskIntoConstraints = false
        emptyStateLabel.translatesAutoresizingMaskIntoConstraints = false

        NSLayoutConstraint.activate([
            contentView.topAnchor.constraint(equalTo: view.topAnchor),
            contentView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            contentView.trailingAnchor.constraint(equalTo: view.trailingAnchor),

            stackView.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 20),
            stackView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            stackView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            contentView.bottomAnchor.constraint(equalTo: stackView.bottomAnchor, constant: 20),

            emptyStateLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            emptyStateLabel.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            emptyStateLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            emptyStateLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
        ])

        stackView.axis = .vertical
        stackView.spacing = 24

        emptyStateLabel.text = "You are not in a team for this hackathon."
        emptyStateLabel.textColor = mutedColor
        emptyStateLabel.font = .systemFont(ofSize: 16)
        emptyStateLabel.textAlignment = .center
        emptyStateLabel.numberOfLines = 0
        emptyStateLabel.isHidden = true
    }

    private func loadTeam() {
        team = TeamDataModel.shared.currentUserTeam(for: hackathonId)

        stackView.arrangedSubviews.forEach { $0.removeFromSuperview() }

        if let team = team {
            emptyStateLabel.isHidden = true
            contentView.isHidden = false
            loadMembers()
            buildMembersSection()
        } else {
            emptyStateLabel.isHidden = false
            contentView.isHidden = true
        }
    }

    private func addHeaderView(teamName: String, showInvite: Bool) {
        let headerStack = UIStackView()
        headerStack.axis = .horizontal
        headerStack.alignment = .center
        headerStack.distribution = .equalSpacing
        
        let label = UILabel()
        label.text = teamName
        label.font = .boldSystemFont(ofSize: 20)
        label.textColor = .white
        headerStack.addArrangedSubview(label)
        
        if showInvite {
            let inviteButton = UIButton(type: .system)
            let config = UIImage.SymbolConfiguration(pointSize: 18, weight: .semibold)
            inviteButton.setImage(UIImage(systemName: "person.badge.plus", withConfiguration: config), for: .normal)
            inviteButton.tintColor = accentBlue
            inviteButton.addTarget(self, action: #selector(openInviteSheet), for: .touchUpInside)
            
            // Add a bit of padding to the hit area
            inviteButton.contentEdgeInsets = UIEdgeInsets(top: 8, left: 8, bottom: 8, right: 8)
            headerStack.addArrangedSubview(inviteButton)
            
            // Adjust headerStack layout to keep button aligned properly
            inviteButton.setContentHuggingPriority(.defaultHigh, for: .horizontal)
            label.setContentHuggingPriority(.defaultLow, for: .horizontal)
        }
        
        stackView.addArrangedSubview(headerStack)
    }

    @objc private func openInviteSheet() {
        guard let hackathon = HackathonDataModel.shared.getHackathon(by: hackathonId) else { return }
        let findTeammatesVC = FindTeammatesViewController(hackathon: hackathon)
        let navController = UINavigationController(rootViewController: findTeammatesVC)
        
        if let sheet = navController.sheetPresentationController {
            sheet.detents = [.large()]
            sheet.prefersGrabberVisible = true
            sheet.preferredCornerRadius = 24
        }
        
        present(navController, animated: true, completion: nil)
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
        members.sort { m1, m2 in
            if m1.role == .leader && m2.role != .leader { return true }
            if m1.role != .leader && m2.role == .leader { return false }
            return m1.user.fullName < m2.user.fullName
        }
    }

    private func buildMembersSection() {
        let isLeader = (team?.leaderId == UserDataModel.shared.getCurrentUser()?.id)
        addHeaderView(teamName: team?.name ?? "Team Members", showInvite: isLeader)

        let membersStack = UIStackView()
        membersStack.axis = .vertical
        membersStack.spacing = 8

        for member in members {
            membersStack.addArrangedSubview(makeMemberRow(member: member))
        }

        stackView.addArrangedSubview(membersStack)
    }

    private func makeMemberRow(member: (user: User, role: TeamMember.TeamRole)) -> UIView {
        let row = UIView()
        row.backgroundColor = cardBackgroundColor
        row.layer.cornerRadius = 12
        row.translatesAutoresizingMaskIntoConstraints = false
        row.heightAnchor.constraint(equalToConstant: 56).isActive = true

        let hStack = UIStackView()
        hStack.axis = .horizontal
        hStack.spacing = 12
        hStack.alignment = .center
        hStack.translatesAutoresizingMaskIntoConstraints = false

        let avatar = UIView()
        avatar.translatesAutoresizingMaskIntoConstraints = false
        avatar.backgroundColor = colorForName(member.user.fullName)
        avatar.layer.cornerRadius = 20
        avatar.widthAnchor.constraint(equalToConstant: 40).isActive = true
        avatar.heightAnchor.constraint(equalToConstant: 40).isActive = true

        let initialsLabel = UILabel()
        initialsLabel.text = initials(from: member.user.fullName)
        initialsLabel.font = .systemFont(ofSize: 14, weight: .semibold)
        initialsLabel.textColor = .white
        initialsLabel.translatesAutoresizingMaskIntoConstraints = false
        avatar.addSubview(initialsLabel)
        NSLayoutConstraint.activate([
            initialsLabel.centerXAnchor.constraint(equalTo: avatar.centerXAnchor),
            initialsLabel.centerYAnchor.constraint(equalTo: avatar.centerYAnchor),
        ])

        let nameLabel = UILabel()
        nameLabel.text = member.user.fullName
        nameLabel.font = .systemFont(ofSize: 16, weight: .semibold)
        nameLabel.textColor = .white

        let badge = UILabel()
        badge.text = member.role == .leader ? "Leader" : "Member"
        badge.font = .systemFont(ofSize: 12, weight: .semibold)
        badge.textColor = .white
        badge.backgroundColor = member.role == .leader ? accentBlue : mutedColor
        badge.layer.cornerRadius = 8
        badge.clipsToBounds = true
        badge.textAlignment = .center

        let badgeContainer = UIView()
        badgeContainer.backgroundColor = .clear
        badgeContainer.addSubview(badge)
        badge.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            badge.topAnchor.constraint(equalTo: badgeContainer.topAnchor, constant: 4),
            badge.bottomAnchor.constraint(equalTo: badgeContainer.bottomAnchor, constant: -4),
            badge.leadingAnchor.constraint(equalTo: badgeContainer.leadingAnchor),
            badge.trailingAnchor.constraint(equalTo: badgeContainer.trailingAnchor)
        ])
        
        // Give badge some intrinsic width by adding left/right padding inside it
        badge.widthAnchor.constraint(greaterThanOrEqualToConstant: 60).isActive = true

        hStack.addArrangedSubview(avatar)
        hStack.addArrangedSubview(nameLabel)
        hStack.addArrangedSubview(UIView())
        hStack.addArrangedSubview(badgeContainer)

        row.addSubview(hStack)
        NSLayoutConstraint.activate([
            hStack.topAnchor.constraint(equalTo: row.topAnchor),
            hStack.bottomAnchor.constraint(equalTo: row.bottomAnchor),
            hStack.leadingAnchor.constraint(equalTo: row.leadingAnchor, constant: 16),
            hStack.trailingAnchor.constraint(equalTo: row.trailingAnchor, constant: -16),
        ])

        return row
    }

    private func initials(from name: String) -> String {
        name.components(separatedBy: " ")
            .prefix(2)
            .compactMap { $0.first }
            .map { String($0).uppercased() }
            .joined()
    }

    private func colorForName(_ name: String) -> UIColor {
        let colors: [UIColor] = [
            accentBlue,
            UIColor(red: 0.55, green: 0.38, blue: 0.96, alpha: 1.0),
            UIColor(red: 0.30, green: 0.69, blue: 0.31, alpha: 1.0),
        ]
        return colors[abs(name.hashValue) % colors.count]
    }

    func indicatorInfo(for pagerTabStripController: PagerTabStripViewController) -> IndicatorInfo {
        return IndicatorInfo(title: "My Team")
    }
}

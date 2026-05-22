//
//  OrganizerTeamsViewController.swift
//  HackMate
//
//  Shows ALL teams registered for a hackathon (organizer view).
//

import UIKit

class OrganizerTeamsViewController: UIViewController, UITableViewDataSource, UITableViewDelegate {

    // MARK: - Properties
    private let hackathonId: UUID
    private var teams: [Team] = []
    private var displayedTeams: [Team] = []
    private var hackathon: Hackathon?
    private let previewLimit = 3

    // MARK: - UI Elements
    private let tableView = UITableView()
    private let emptyStateLabel = UILabel()
    private let activityIndicator = UIActivityIndicatorView(style: .medium)
    private let headerStack = UIStackView()
    private let titleLabel = UILabel()
    private let seeAllButton = UIButton(type: .system)

    // MARK: - Init
    init(hackathonId: UUID) {
        self.hackathonId = hackathonId
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(red: 0.06, green: 0.07, blue: 0.11, alpha: 1.0)
        hackathon = HackathonDataModel.shared.getHackathon(by: hackathonId)
        setupUI()
        loadTeams()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        loadTeams()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let height = displayedTeams.isEmpty ? 140 : tableView.contentSize.height + 80
        NotificationCenter.default.post(
            name: .hackathonTabContentHeightDidChange,
            object: nil,
            userInfo: ["height": height, "viewController": self]
        )
    }

    // MARK: - Setup
    private func setupUI() {
        headerStack.axis = .horizontal
        headerStack.alignment = .center
        headerStack.distribution = .equalSpacing
        headerStack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(headerStack)

        titleLabel.text = "Teams"
        titleLabel.font = .systemFont(ofSize: 18, weight: .semibold)
        titleLabel.textColor = .white
        headerStack.addArrangedSubview(titleLabel)

        seeAllButton.setTitle("See All", for: .normal)
        seeAllButton.setTitleColor(UIColor(red: 0.357, green: 0.388, blue: 0.917, alpha: 1.0), for: .normal)
        seeAllButton.titleLabel?.font = .systemFont(ofSize: 15, weight: .semibold)
        seeAllButton.addTarget(self, action: #selector(seeAllTapped), for: .touchUpInside)
        headerStack.addArrangedSubview(seeAllButton)

        view.addSubview(tableView)
        view.addSubview(emptyStateLabel)
        view.addSubview(activityIndicator)

        headerStack.translatesAutoresizingMaskIntoConstraints = false
        tableView.translatesAutoresizingMaskIntoConstraints = false
        emptyStateLabel.translatesAutoresizingMaskIntoConstraints = false
        activityIndicator.translatesAutoresizingMaskIntoConstraints = false

        NSLayoutConstraint.activate([
            headerStack.topAnchor.constraint(equalTo: view.topAnchor, constant: 16),
            headerStack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            headerStack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            headerStack.heightAnchor.constraint(equalToConstant: 32),

            tableView.topAnchor.constraint(equalTo: headerStack.bottomAnchor, constant: 16),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),

            emptyStateLabel.topAnchor.constraint(equalTo: headerStack.bottomAnchor, constant: 48),
            emptyStateLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            emptyStateLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),

            activityIndicator.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            activityIndicator.centerYAnchor.constraint(equalTo: view.centerYAnchor)
        ])

        tableView.backgroundColor = .clear
        tableView.separatorStyle = .none
        tableView.isScrollEnabled = false
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 100
        tableView.delegate = self
        tableView.dataSource = self
        if #available(iOS 15.0, *) {
            tableView.sectionHeaderTopPadding = 0
        }
        tableView.register(OrganizerTeamTableViewCell.self, forCellReuseIdentifier: "OrganizerTeamCell")

        emptyStateLabel.text = "No teams registered yet"
        emptyStateLabel.textColor = UIColor(white: 0.6, alpha: 1.0)
        emptyStateLabel.font = .systemFont(ofSize: 16)
        emptyStateLabel.textAlignment = .center
        emptyStateLabel.numberOfLines = 0
        emptyStateLabel.isHidden = true

        activityIndicator.color = .white
        activityIndicator.hidesWhenStopped = true
    }

    // MARK: - Data Loading
    private func loadTeams() {
        activityIndicator.startAnimating()
        emptyStateLabel.isHidden = true
        tableView.isHidden = true
        seeAllButton.isHidden = true

        Task {
            do {
                // Organizer needs all teams for this hackathon, not just teams of current user.
                let fetchedTeams = try await SupabaseDataService.shared.fetchTeams(forHackathon: hackathonId)

                // Auxiliary data should not block team list rendering.
                try? await TeamMemberDataModel.shared.fetchTeamMembersFromSupabase()
                try? await UserDataModel.shared.fetchUsersFromSupabase()

                await MainActor.run {
                    teams = fetchedTeams
                    displayedTeams = Array(teams.prefix(previewLimit))
                    let isEmpty = teams.isEmpty
                    emptyStateLabel.isHidden = !isEmpty
                    tableView.isHidden = isEmpty
                    updateSeeAllVisibility()
                    tableView.reloadData()
                    activityIndicator.stopAnimating()
                }
            } catch {
                await MainActor.run {
                    displayedTeams = []
                    emptyStateLabel.text = "Failed to load teams"
                    emptyStateLabel.isHidden = false
                    tableView.isHidden = true
                    updateSeeAllVisibility()
                    activityIndicator.stopAnimating()
                }
            }
        }
    }

    private func updateSeeAllVisibility() {
        seeAllButton.isHidden = teams.count < previewLimit
    }

    @objc private func seeAllTapped() {
        let allTeamsVC = AllTeamsViewController(teams: teams, hackathon: hackathon)
        let navController = UINavigationController(rootViewController: allTeamsVC)
        navController.modalPresentationStyle = .fullScreen
        present(navController, animated: true)
    }

    // MARK: - UITableViewDataSource
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return displayedTeams.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: "OrganizerTeamCell", for: indexPath) as? OrganizerTeamTableViewCell else {
            return UITableViewCell()
        }

        let team = displayedTeams[indexPath.row]
        let memberCount = TeamMemberDataModel.shared.getMembers(forTeam: team.id).count
        let maxMembers = hackathon?.teamSize ?? 4
        let leaderName = UserDataModel.shared.getAllUsers().first(where: { $0.id == team.leaderId })?.fullName ?? "Unknown"

        let placeholderImage = makeInitialsImage(for: team.name)
        cell.configure(
            teamName: team.name,
            leaderName: leaderName,
            memberCount: memberCount,
            maxMembers: maxMembers,
            teamIcon: placeholderImage
        )

        return cell
    }

    // MARK: - UITableViewDelegate
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let team = displayedTeams[indexPath.row]
        showTeamDetail(team: team)
    }

    // MARK: - Navigation
    private func showTeamDetail(team: Team) {
        let storyboard = UIStoryboard(name: "Teams", bundle: nil)
        guard let teamVC = storyboard.instantiateViewController(
            withIdentifier: "ViewTeamInTeamsViewController"
        ) as? ViewTeamInTeamsViewController else { return }

        teamVC.team = team
        teamVC.hackathon = hackathon
        teamVC.isOrganizerView = true
        teamVC.navigationItem.leftBarButtonItem = UIBarButtonItem(
            barButtonSystemItem: .close,
            target: self,
            action: #selector(dismissPresentedTeamDetail)
        )

        let navController = UINavigationController(rootViewController: teamVC)
        navController.modalPresentationStyle = .fullScreen
        present(navController, animated: true)
    }

    @objc private func dismissPresentedTeamDetail() {
        dismiss(animated: true)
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
            UIColor(red: 1.0, green: 0.60, blue: 0.0, alpha: 1.0),
            UIColor(red: 0.20, green: 0.60, blue: 0.86, alpha: 1.0),
        ]
        let bgColor = colors[abs(name.hashValue) % colors.count]

        let size = CGSize(width: 48, height: 48)
        return UIGraphicsImageRenderer(size: size).image { ctx in
            bgColor.setFill()
            ctx.fill(CGRect(origin: .zero, size: size))
            let attrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 18, weight: .semibold),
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
}

final class AllTeamsViewController: UIViewController, UITableViewDataSource, UITableViewDelegate {

    private let teams: [Team]
    private let hackathon: Hackathon?

    private let tableView = UITableView()
    private let emptyStateLabel = UILabel()

    init(teams: [Team], hackathon: Hackathon?) {
        self.teams = teams
        self.hackathon = hackathon
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "All Teams"
        view.backgroundColor = UIColor(red: 0.06, green: 0.07, blue: 0.11, alpha: 1.0)
        navigationItem.leftBarButtonItem = UIBarButtonItem(
            barButtonSystemItem: .close,
            target: self,
            action: #selector(closeTapped)
        )

        let appearance = UINavigationBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = UIColor(red: 0.06, green: 0.07, blue: 0.11, alpha: 1.0)
        appearance.titleTextAttributes = [.foregroundColor: UIColor.white]
        navigationController?.navigationBar.standardAppearance = appearance
        navigationController?.navigationBar.scrollEdgeAppearance = appearance
        navigationController?.navigationBar.tintColor = .white

        setupUI()
        updateUI()
    }

    private func setupUI() {
        view.addSubview(tableView)
        view.addSubview(emptyStateLabel)

        tableView.translatesAutoresizingMaskIntoConstraints = false
        emptyStateLabel.translatesAutoresizingMaskIntoConstraints = false

        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),

            emptyStateLabel.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            emptyStateLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            emptyStateLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24)
        ])

        tableView.backgroundColor = .clear
        tableView.separatorStyle = .none
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 100
        tableView.delegate = self
        tableView.dataSource = self
        tableView.register(OrganizerTeamTableViewCell.self, forCellReuseIdentifier: "OrganizerTeamCell")
        if #available(iOS 15.0, *) {
            tableView.sectionHeaderTopPadding = 0
        }

        emptyStateLabel.text = "No teams registered yet"
        emptyStateLabel.textColor = UIColor(white: 0.6, alpha: 1.0)
        emptyStateLabel.font = .systemFont(ofSize: 16)
        emptyStateLabel.textAlignment = .center
        emptyStateLabel.numberOfLines = 0
        emptyStateLabel.isHidden = true
    }

    private func updateUI() {
        let isEmpty = teams.isEmpty
        tableView.isHidden = isEmpty
        emptyStateLabel.isHidden = !isEmpty
    }

    @objc private func closeTapped() {
        dismiss(animated: true)
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return teams.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: "OrganizerTeamCell", for: indexPath) as? OrganizerTeamTableViewCell else {
            return UITableViewCell()
        }

        let team = teams[indexPath.row]
        let memberCount = TeamMemberDataModel.shared.getMembers(forTeam: team.id).count
        let maxMembers = hackathon?.teamSize ?? 4
        let leaderName = UserDataModel.shared.getAllUsers().first(where: { $0.id == team.leaderId })?.fullName ?? "Unknown"

        let placeholderImage = makeInitialsImage(for: team.name)
        cell.configure(
            teamName: team.name,
            leaderName: leaderName,
            memberCount: memberCount,
            maxMembers: maxMembers,
            teamIcon: placeholderImage
        )

        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let team = teams[indexPath.row]
        let storyboard = UIStoryboard(name: "Teams", bundle: nil)
        guard let teamVC = storyboard.instantiateViewController(
            withIdentifier: "ViewTeamInTeamsViewController"
        ) as? ViewTeamInTeamsViewController else { return }

        teamVC.team = team
        teamVC.hackathon = hackathon
        teamVC.isOrganizerView = true
        navigationController?.pushViewController(teamVC, animated: true)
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
            UIColor(red: 1.0, green: 0.60, blue: 0.0, alpha: 1.0),
            UIColor(red: 0.20, green: 0.60, blue: 0.86, alpha: 1.0),
        ]
        let bgColor = colors[abs(name.hashValue) % colors.count]

        let size = CGSize(width: 48, height: 48)
        return UIGraphicsImageRenderer(size: size).image { ctx in
            bgColor.setFill()
            ctx.fill(CGRect(origin: .zero, size: size))
            let attrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 18, weight: .semibold),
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
}

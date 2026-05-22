//
//  HackathonSubmissionsViewController.swift
//  HackMate
//
//  Created by Manik Lakhanpal on 17/12/25.
//

import UIKit
import XLPagerTabStrip

class HackathonSubmissionsViewController: UIViewController, IndicatorInfoProvider, UITableViewDataSource, UITableViewDelegate {
    
    // MARK: - Properties
    private var hackathonId: UUID?
    private var submissions: [Submission] = []
    private var teamNamesById: [UUID: String] = [:]
    private let organizerPreviewLimit = 3
    /// When true (organizer view), hide Add Submission and show read-only detail on tap.
    private var isOrganizerView: Bool = false
    
    // MARK: - UI Elements
    private let tableView = UITableView()
    private let emptyStateLabel = UILabel()
    private let addButton = UIButton(type: .system)
    private let headerStack = UIStackView()
    
    // MARK: - Init
    init(hackathonId: UUID, isOrganizerView: Bool = false) {
        self.hackathonId = hackathonId
        self.isOrganizerView = isOrganizerView
        super.init(nibName: nil, bundle: nil)
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
    }
    
    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(red: 0.06, green: 0.07, blue: 0.11, alpha: 1.0)
        setupUI()
        loadSubmissions()
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        loadSubmissions()
    }
    
    // MARK: - Setup
    private func setupUI() {
        // Header with title and Add button
        headerStack.axis = .horizontal
        headerStack.alignment = .center
        headerStack.distribution = .equalSpacing
        headerStack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(headerStack)
        
        let headerLabel = UILabel()
        headerLabel.text = "Project Submissions"
        headerLabel.font = .systemFont(ofSize: 18, weight: .semibold)
        headerLabel.textColor = .white
        headerStack.addArrangedSubview(headerLabel)
        
        addButton.setTitle("Add Submission", for: .normal)
        addButton.setTitleColor(UIColor(red: 0.33, green: 0.38, blue: 0.96, alpha: 1.0), for: .normal)
        addButton.titleLabel?.font = .systemFont(ofSize: 15, weight: .semibold)
        addButton.addTarget(self, action: #selector(headerActionTapped), for: .touchUpInside)
        headerStack.addArrangedSubview(addButton)
        
        // TableView
        view.addSubview(tableView)
        tableView.translatesAutoresizingMaskIntoConstraints = false
        tableView.backgroundColor = .clear
        tableView.separatorStyle = .none
        tableView.isScrollEnabled = false
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 120
        tableView.delegate = self
        tableView.dataSource = self
        if #available(iOS 15.0, *) {
            tableView.sectionHeaderTopPadding = 0
        }
        
        // Register Cell
        tableView.register(SubmissionTableViewCell.self, forCellReuseIdentifier: "SubmissionCell")
        
        // Empty State Label
        view.addSubview(emptyStateLabel)
        emptyStateLabel.translatesAutoresizingMaskIntoConstraints = false
        emptyStateLabel.text = isOrganizerView ? "No submissions yet." : "No submissions yet.\nTap \"Add Submission\" to submit your project."
        emptyStateLabel.textColor = UIColor(white: 0.6, alpha: 1.0)
        emptyStateLabel.font = .systemFont(ofSize: 16)
        emptyStateLabel.textAlignment = .center
        emptyStateLabel.numberOfLines = 0
        emptyStateLabel.isHidden = true
        
        // Constraints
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
            emptyStateLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24)
        ])
    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let visibleSubmissions = submissionsForCurrentView()
        let height = visibleSubmissions.isEmpty ? 140 : tableView.contentSize.height + 80
        NotificationCenter.default.post(
            name: .hackathonTabContentHeightDidChange,
            object: nil,
            userInfo: ["height": height, "viewController": self]
        )
    }
    
    private func loadSubmissions() {
        guard let hackathonId = hackathonId else { return }
        
        Task {
            do {
                let fromSupabase = try await SupabaseDataService.shared.fetchSubmissions(forHackathon: hackathonId)
                let teamsForHackathon = (try? await SupabaseDataService.shared.fetchTeams(forHackathon: hackathonId)) ?? []
                await MainActor.run {
                    // Local is source of truth for submissions we own/edited.
                    // Use Supabase only for entries not present locally (e.g. teammates').
                    let localSubs = SubmissionDataModel.shared.getSubmissions(forHackathon: hackathonId)
                    let localIds = Set(localSubs.map { $0.id })
                    let remoteOnly = fromSupabase.filter { !localIds.contains($0.id) }
                    self.submissions = localSubs + remoteOnly
                    self.submissions.sort { $0.submittedAt > $1.submittedAt }

                    let cachedHackathonTeams = TeamDataModel.shared.getTeams(forHackathon: hackathonId)
                    let cachedMap = Dictionary(uniqueKeysWithValues: cachedHackathonTeams.map { ($0.id, $0.name) })
                    let remoteMap = Dictionary(uniqueKeysWithValues: teamsForHackathon.map { ($0.id, $0.name) })
                    self.teamNamesById = cachedMap.merging(remoteMap) { _, remote in remote }

                    self.updateUI()
                }
            } catch {
                await MainActor.run {
                    self.submissions = SubmissionDataModel.shared.getSubmissions(forHackathon: hackathonId)
                    let cachedHackathonTeams = TeamDataModel.shared.getTeams(forHackathon: hackathonId)
                    self.teamNamesById = Dictionary(uniqueKeysWithValues: cachedHackathonTeams.map { ($0.id, $0.name) })
                    self.updateUI()
                }
            }
        }
    }
    
    private func updateUI() {
        let visibleSubmissions = submissionsForCurrentView()
        let isEmpty = visibleSubmissions.isEmpty
        emptyStateLabel.isHidden = !isEmpty
        tableView.isHidden = isEmpty
        tableView.reloadData()
        updateHeaderActionState()
    }

    private func submissionsForCurrentView() -> [Submission] {
        guard isOrganizerView else { return submissions }
        return Array(submissions.prefix(organizerPreviewLimit))
    }

    private func isHackathonCompleted() -> Bool {
        guard let hackathonId = hackathonId else { return false }
        return HackathonDataModel.shared.getHackathon(by: hackathonId)?.isCompleted == true
    }

    private func showHackathonCompletedSubmissionAlert() {
        let alert = UIAlertController(
            title: "Hackathon Completed",
            message: "This hackathon is completed. You can no longer add or edit submissions.",
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
    
    private func updateHeaderActionState() {
        if isOrganizerView {
            addButton.setTitle("See All", for: .normal)
            addButton.isHidden = submissions.count < organizerPreviewLimit
            return
        }

        addButton.setTitle("Add Submission", for: .normal)
        guard let hackathonId = hackathonId else {
            addButton.isHidden = true
            return
        }
        guard let team = TeamDataModel.shared.currentUserTeam(for: hackathonId) else {
            addButton.isHidden = true
            return
        }
        addButton.isHidden = isHackathonCompleted()
    }

    @objc private func headerActionTapped() {
        if isOrganizerView {
            seeAllTapped()
            return
        }
        addSubmissionTapped()
    }

    @objc private func seeAllTapped() {
        let allSubmissionsVC = AllSubmissionsViewController(
            submissions: submissions,
            teamNamesById: teamNamesById,
            hackathon: hackathonId.flatMap { HackathonDataModel.shared.getHackathon(by: $0) }
        )
        let navController = UINavigationController(rootViewController: allSubmissionsVC)
        navController.modalPresentationStyle = .fullScreen
        present(navController, animated: true)
    }
    
    @objc private func addSubmissionTapped() {
        if isHackathonCompleted() {
            showHackathonCompletedSubmissionAlert()
            return
        }

        guard let hackathonId = hackathonId,
              let team = TeamDataModel.shared.currentUserTeam(for: hackathonId) else {
            let alert = UIAlertController(title: "No Team", message: "You need to join or create a team before submitting.", preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "OK", style: .default))
            present(alert, animated: true)
            return
        }
        
        let createVC = CreateSubmissionViewController()
        createVC.hackathonId = hackathonId
        createVC.teamId = team.id
        createVC.onSaved = { [weak self] in
            self?.loadSubmissions()
        }
        let nav = UINavigationController(rootViewController: createVC)
        nav.modalPresentationStyle = .pageSheet
        if let sheet = nav.sheetPresentationController {
            sheet.detents = [.large()]
        }
        present(nav, animated: true)
    }

    // MARK: - TableView Data Source
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return submissionsForCurrentView().count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: "SubmissionCell", for: indexPath) as? SubmissionTableViewCell else {
            return UITableViewCell()
        }

        let visibleSubmissions = submissionsForCurrentView()
        let submission = visibleSubmissions[indexPath.row]
        let teamName = teamNamesById[submission.teamId] ?? TeamDataModel.shared.getTeam(by: submission.teamId)?.name
        cell.configure(with: submission, teamName: teamName, isOrganizerView: isOrganizerView)
        return cell
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let visibleSubmissions = submissionsForCurrentView()
        let submission = visibleSubmissions[indexPath.row]
        guard let hackathonId = hackathonId else { return }

        if isOrganizerView {
            // Organizer: show read-only detail
            let detailVC = SubmissionDetailViewController()
            detailVC.submission = submission
            detailVC.hackathon = HackathonDataModel.shared.getHackathon(by: hackathonId)
            let nav = UINavigationController(rootViewController: detailVC)
            nav.modalPresentationStyle = .pageSheet
            if let sheet = nav.sheetPresentationController {
                sheet.detents = [.large()]
            }
            present(nav, animated: true)
            return
        }

        // Participant: edit own submission, view others read-only
        let team = TeamDataModel.shared.currentUserTeam(for: hackathonId)
        if let team = team, submission.teamId == team.id {
            let isCompleted = isHackathonCompleted()
            if submission.status == .draft {
                if isCompleted {
                    showHackathonCompletedSubmissionAlert()
                    return
                }

                // Draft → go straight to the edit form
                let createVC = CreateSubmissionViewController()
                createVC.hackathonId = hackathonId
                createVC.teamId = submission.teamId
                createVC.existingSubmission = submission
                createVC.onSaved = { [weak self] in
                    self?.loadSubmissions()
                }
                let nav = UINavigationController(rootViewController: createVC)
                nav.modalPresentationStyle = .pageSheet
                if let sheet = nav.sheetPresentationController {
                    sheet.detents = [.large()]
                }
                present(nav, animated: true)
            } else {
                // Non-draft → read-only detail; pencil shown only before hackathon end date
                let hackathon = HackathonDataModel.shared.getHackathon(by: hackathonId)
                let detailVC = SubmissionDetailViewController()
                detailVC.submission = submission
                detailVC.hackathon = hackathon
                detailVC.canEdit = !isCompleted && (hackathon.map { Date() < $0.dates.end } ?? false)
                detailVC.onEdit = { [weak self] in
                    guard let self = self else { return }

                    if self.isHackathonCompleted() {
                        self.showHackathonCompletedSubmissionAlert()
                        return
                    }

                    let createVC = CreateSubmissionViewController()
                    createVC.hackathonId = hackathonId
                    createVC.teamId = submission.teamId
                    createVC.existingSubmission = submission
                    createVC.onSaved = { [weak self] in
                        self?.loadSubmissions()
                    }
                    let nav = UINavigationController(rootViewController: createVC)
                    nav.modalPresentationStyle = .pageSheet
                    if let sheet = nav.sheetPresentationController {
                        sheet.detents = [.large()]
                    }
                    self.present(nav, animated: true)
                }
                let nav = UINavigationController(rootViewController: detailVC)
                nav.modalPresentationStyle = .pageSheet
                if let sheet = nav.sheetPresentationController {
                    sheet.detents = [.large()]
                }
                present(nav, animated: true)
            }
        } else {
            let detailVC = SubmissionDetailViewController()
            detailVC.submission = submission
            detailVC.hackathon = HackathonDataModel.shared.getHackathon(by: hackathonId)
            let nav = UINavigationController(rootViewController: detailVC)
            nav.modalPresentationStyle = .pageSheet
            if let sheet = nav.sheetPresentationController {
                sheet.detents = [.large()]
            }
            present(nav, animated: true)
        }
    }

    // MARK: - Swipe to Delete
    func tableView(_ tableView: UITableView, trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath) -> UISwipeActionsConfiguration? {
        guard !isOrganizerView else { return nil }
        guard let hackathonId = hackathonId else { return nil }

        let submission = submissions[indexPath.row]
        guard submission.status == .draft else { return nil }

        let team = TeamDataModel.shared.currentUserTeam(for: hackathonId)
        guard let team = team, submission.teamId == team.id else { return nil }

        let deleteAction = UIContextualAction(style: .destructive, title: nil) { [weak self] _, _, completionHandler in
            guard let self = self else { completionHandler(false); return }

            let alert = UIAlertController(
                title: "Delete Draft?",
                message: "\"\(submission.title)\" will be permanently deleted.",
                preferredStyle: .alert
            )
            alert.addAction(UIAlertAction(title: "Cancel", style: .cancel) { _ in
                completionHandler(false)
            })
            alert.addAction(UIAlertAction(title: "Delete", style: .destructive) { _ in
                // Optimistic removal
                self.submissions.remove(at: indexPath.row)
                tableView.deleteRows(at: [indexPath], with: .automatic)

                Task {
                    SubmissionDataModel.shared.deleteSubmission(by: submission.id)
                    try? await SupabaseDataService.shared.deleteSubmission(id: submission.id)
                }

                completionHandler(true)
            })
            self.present(alert, animated: true)
        }
        deleteAction.image = UIImage(systemName: "trash.fill")
        deleteAction.backgroundColor = .systemRed

        return UISwipeActionsConfiguration(actions: [deleteAction])
    }

    // MARK: - IndicatorInfoProvider
    func indicatorInfo(for pagerTabStripController: PagerTabStripViewController) -> IndicatorInfo {
        return IndicatorInfo(title: "Submissions")
    }
}

final class AllSubmissionsViewController: UIViewController, UITableViewDataSource, UITableViewDelegate {

    private let submissions: [Submission]
    private let teamNamesById: [UUID: String]
    private let hackathon: Hackathon?

    private let tableView = UITableView()
    private let emptyStateLabel = UILabel()

    init(submissions: [Submission], teamNamesById: [UUID: String], hackathon: Hackathon?) {
        self.submissions = submissions
        self.teamNamesById = teamNamesById
        self.hackathon = hackathon
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "All Submissions"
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
        tableView.estimatedRowHeight = 120
        tableView.delegate = self
        tableView.dataSource = self
        tableView.register(SubmissionTableViewCell.self, forCellReuseIdentifier: "SubmissionCell")
        if #available(iOS 15.0, *) {
            tableView.sectionHeaderTopPadding = 0
        }

        emptyStateLabel.text = "No submissions yet."
        emptyStateLabel.textColor = UIColor(white: 0.6, alpha: 1.0)
        emptyStateLabel.font = .systemFont(ofSize: 16)
        emptyStateLabel.textAlignment = .center
        emptyStateLabel.numberOfLines = 0
        emptyStateLabel.isHidden = true
    }

    private func updateUI() {
        let isEmpty = submissions.isEmpty
        tableView.isHidden = isEmpty
        emptyStateLabel.isHidden = !isEmpty
        tableView.reloadData()
    }

    @objc private func closeTapped() {
        dismiss(animated: true)
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return submissions.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: "SubmissionCell", for: indexPath) as? SubmissionTableViewCell else {
            return UITableViewCell()
        }

        let submission = submissions[indexPath.row]
        let teamName = teamNamesById[submission.teamId] ?? TeamDataModel.shared.getTeam(by: submission.teamId)?.name
        cell.configure(with: submission, teamName: teamName, isOrganizerView: true)
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let detailVC = SubmissionDetailViewController()
        detailVC.submission = submissions[indexPath.row]
        detailVC.hackathon = hackathon
        let nav = UINavigationController(rootViewController: detailVC)
        nav.modalPresentationStyle = .pageSheet
        if let sheet = nav.sheetPresentationController {
            sheet.detents = [.large()]
        }
        present(nav, animated: true)
    }
}

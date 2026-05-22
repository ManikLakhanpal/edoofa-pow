//
//  HackathonAnnouncementsViewController.swift
//  HackMate
//
//  Created by Manik Lakhanpal on 17/12/25.
//

import UIKit
import XLPagerTabStrip

class HackathonAnnouncementsViewController: UIViewController, IndicatorInfoProvider, UITableViewDataSource, UITableViewDelegate {

    private let hackathonId: UUID
    private var announcements: [HackathonAnnouncement] = []
    private var allAnnouncements: [HackathonAnnouncement] = []
    
    private let tableView = UITableView()
    private let emptyStateLabel = UILabel()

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
        loadAnnouncements()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        loadAnnouncements()
    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let height = announcements.isEmpty ? 120 : tableView.contentSize.height + 24
        NotificationCenter.default.post(
            name: .hackathonTabContentHeightDidChange,
            object: nil,
            userInfo: ["height": height, "viewController": self]
        )
    }
    
    private func setupUI() {
        view.addSubview(tableView)
        view.addSubview(emptyStateLabel)
        
        tableView.translatesAutoresizingMaskIntoConstraints = false
        emptyStateLabel.translatesAutoresizingMaskIntoConstraints = false
        
        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.topAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            
            emptyStateLabel.topAnchor.constraint(equalTo: view.topAnchor, constant: 24),
            emptyStateLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            emptyStateLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24)
        ])
        
        tableView.backgroundColor = .clear
        tableView.separatorStyle = .none
        tableView.isScrollEnabled = false
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 110
        tableView.delegate = self
        tableView.dataSource = self
        if #available(iOS 15.0, *) {
            tableView.sectionHeaderTopPadding = 0
        }
        
        // Register Cell
        tableView.register(AnnouncementTableViewCell.self, forCellReuseIdentifier: "AnnouncementCell")
        
        emptyStateLabel.text = "No announcements yet"
        emptyStateLabel.textColor = UIColor(white: 0.6, alpha: 1.0)
        emptyStateLabel.font = .systemFont(ofSize: 16)
        emptyStateLabel.textAlignment = .center
        emptyStateLabel.numberOfLines = 0
        emptyStateLabel.isHidden = true
    }
    
    private func loadAnnouncements() {
        Task {
            // First, fetch latest announcements from Supabase
            do {
                let remote = try await SupabaseDataService.shared.fetchHackathonAnnouncements(hackathonId: hackathonId)
                
                // Merge remote announcements into local cache to keep offline store up to date
                if !remote.isEmpty {
                    for announcement in remote {
                        // Avoid naive duplicates by checking existing IDs
                        let existing = HackathonAnnouncementDataModel.shared
                            .getAnnouncements(forHackathon: hackathonId)
                        if !existing.contains(where: { $0.id == announcement.id }) {
                            HackathonAnnouncementDataModel.shared.addAnnouncement(announcement)
                        }
                    }
                }
            } catch {
                // If Supabase fetch fails, fall back silently to local cache
                print("⚠️ Failed to fetch hackathon announcements from Supabase: \(error)")
            }
            
            // Always read from local data model as the single UI source of truth
            let local = HackathonAnnouncementDataModel.shared.getAnnouncements(forHackathon: hackathonId)
            
            await MainActor.run {
                self.allAnnouncements = local
                self.announcements = Array(local.prefix(6))
                self.tableView.tableHeaderView = self.buildSeeAllHeader()
                self.tableView.tableFooterView = nil
                self.tableView.reloadData()
                
                let isEmpty = self.announcements.isEmpty
                self.emptyStateLabel.isHidden = !isEmpty
                self.tableView.isHidden = isEmpty
            }
        }
    }

    private func buildSeeAllHeader() -> UIView? {
        guard allAnnouncements.count > 6 else { return nil }
        let container = UIView(frame: CGRect(x: 0, y: 0, width: tableView.bounds.width, height: 40))
        container.backgroundColor = .clear
        let btn = UIButton(type: .system)
        btn.setTitle("See All", for: .normal)
        btn.setTitleColor(UIColor(red: 0.357, green: 0.388, blue: 0.917, alpha: 1.0), for: .normal)
        btn.titleLabel?.font = .systemFont(ofSize: 15, weight: .semibold)
        btn.translatesAutoresizingMaskIntoConstraints = false
        btn.addTarget(self, action: #selector(seeAllTapped), for: .touchUpInside)
        container.addSubview(btn)
        NSLayoutConstraint.activate([
            btn.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -16),
            btn.centerYAnchor.constraint(equalTo: container.centerYAnchor)
        ])
        return container
    }

    @objc private func seeAllTapped() {
        let vc = AllAnnouncementsViewController(announcements: allAnnouncements)
        let navVC = navigationController ?? parent?.navigationController
        navVC?.pushViewController(vc, animated: true)
    }

    // MARK: - TableView Data Source
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return announcements.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: "AnnouncementCell", for: indexPath) as? AnnouncementTableViewCell else {
            return UITableViewCell()
        }
        cell.configure(with: announcements[indexPath.row])
        return cell
    }

    // MARK: - IndicatorInfoProvider
    func indicatorInfo(for pagerTabStripController: PagerTabStripViewController) -> IndicatorInfo {
        return IndicatorInfo(title: "Announcements")
    }
}

// MARK: - All Announcements Page

final class AllAnnouncementsViewController: UIViewController, UITableViewDataSource, UITableViewDelegate {

    private let announcements: [HackathonAnnouncement]
    private let tableView = UITableView()
    private var customHeaderView: UIView?

    init(announcements: [HackathonAnnouncement]) {
        self.announcements = announcements
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "All Announcements"
        view.backgroundColor = UIColor(red: 0.06, green: 0.07, blue: 0.11, alpha: 1.0)
        setupCustomHeader()
        setupTableView()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.navigationBar.isHidden = true
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        navigationController?.navigationBar.isHidden = true
    }

    private func setupCustomHeader() {
        let headerView = UIView()
        headerView.backgroundColor = UIColor(red: 0.06, green: 0.07, blue: 0.11, alpha: 1.0)
        headerView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(headerView)

        let backButton = UIButton(type: .system)
        let chevronConfig = UIImage.SymbolConfiguration(pointSize: 16, weight: .semibold)
        backButton.setImage(UIImage(systemName: "chevron.left", withConfiguration: chevronConfig), for: .normal)
        backButton.tintColor = .white
        backButton.backgroundColor = UIColor.white.withAlphaComponent(0.12)
        backButton.layer.cornerRadius = 18
        backButton.translatesAutoresizingMaskIntoConstraints = false
        backButton.addTarget(self, action: #selector(backTapped), for: .touchUpInside)
        headerView.addSubview(backButton)

        let titleLabel = UILabel()
        titleLabel.text = "All Announcements"
        titleLabel.font = .systemFont(ofSize: 18, weight: .semibold)
        titleLabel.textColor = .white
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        headerView.addSubview(titleLabel)

        NSLayoutConstraint.activate([
            headerView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            headerView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            headerView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            headerView.heightAnchor.constraint(equalToConstant: 56),

            backButton.leadingAnchor.constraint(equalTo: headerView.leadingAnchor, constant: 16),
            backButton.centerYAnchor.constraint(equalTo: headerView.centerYAnchor),
            backButton.widthAnchor.constraint(equalToConstant: 36),
            backButton.heightAnchor.constraint(equalToConstant: 36),

            titleLabel.centerXAnchor.constraint(equalTo: headerView.centerXAnchor),
            titleLabel.centerYAnchor.constraint(equalTo: headerView.centerYAnchor)
        ])

        // store header reference for tableView pinning
        self.customHeaderView = headerView
    }

    @objc private func backTapped() {
        navigationController?.popViewController(animated: true)
    }

    private func setupTableView() {
        tableView.translatesAutoresizingMaskIntoConstraints = false
        tableView.backgroundColor = .clear
        tableView.separatorStyle = .none
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 110
        tableView.delegate = self
        tableView.dataSource = self
        tableView.register(AnnouncementTableViewCell.self, forCellReuseIdentifier: "AnnouncementCell")
        if #available(iOS 15.0, *) { tableView.sectionHeaderTopPadding = 0 }
        view.addSubview(tableView)
        guard let header = customHeaderView else { return }
        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: header.bottomAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor)
        ])
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return announcements.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: "AnnouncementCell", for: indexPath) as? AnnouncementTableViewCell else {
            return UITableViewCell()
        }
        cell.configure(with: announcements[indexPath.row])
        return cell
    }
}

//
//  OrganizerHomeViewController.swift
//  HackMate
//
//  Created by Manik Lakhanpal on 19/11/25.
//

import UIKit

class OrganizerHomeViewController: UIViewController {
    
    // MARK: - Outlets
    @IBOutlet weak var tableView: UITableView!
    @IBOutlet weak var filterSegmentedControl: UISegmentedControl!
    @IBOutlet weak var sectionHeaderLabel: UILabel!
    @IBOutlet weak var emptyStateLabel: UILabel!

    /// Inline filter button placed to the right of the section header label.
    private var inlineFilterButton: UIButton!
    
    // MARK: - Filter
    private enum HackathonFilter: String {
        case all = "All"
        case upcoming = "Upcoming"
        case ongoing = "Ongoing"
        case past = "Past"
    }
    private var activeFilter: HackathonFilter = .all

    // MARK: - Properties
    private var organizerHackathons: [Hackathon] = []
    private var displayedHackathons: [Hackathon] = []
    private let hackathonManager = HackathonDataModel.shared
    /// Current text entered in the search bar. Empty string means no active search.
    private var searchQuery = ""
    
    private let searchController = UISearchController(searchResultsController: nil)

    private let showHackathonDetailsSegueIdentifier = "ShowViewHackathonDetails"
    
    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupTableView()
        loadHackathons()
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        loadHackathons()
        updateGreeting()
    }

    
    // MARK: - Setup
    private func setupUI() {
        view.backgroundColor = UIColor(red: 0.067, green: 0.071, blue: 0.118, alpha: 1.0)
        
        navigationItem.title = "Home"
        navigationController?.navigationBar.prefersLargeTitles = true
        navigationController?.navigationBar.largeTitleTextAttributes = [.foregroundColor: UIColor.white]
        navigationController?.navigationBar.tintColor = .white
        
        // Hide navigation bar back button text
        navigationItem.backBarButtonItem = UIBarButtonItem(title: "", style: .plain, target: nil, action: nil)
        
        setupAddButton()
        setupInlineFilterButton()
        setupSearchController()
        filterSegmentedControl.isHidden = true
    }
    
    private func updateGreeting() {
        Task {
            if let userInfo = await SupabaseManager.shared.currentUserInfo() {
                var nameToUse = userInfo.fullName
                if nameToUse.isEmpty {
                    nameToUse = userInfo.organizationName
                }
                if nameToUse.isEmpty {
                    nameToUse = userInfo.username
                }
                
                let nameParts = nameToUse.split(separator: " ")
                let firstName = nameParts.first.map(String.init) ?? ""
                let greeting = firstName.isEmpty ? "Hi!" : "Hi, \(firstName)"
                
                await MainActor.run {
                    self.navigationItem.title = greeting
                }
            }
        }
    }
    
    private func setupSearchController() {
        searchController.searchResultsUpdater = self
        searchController.obscuresBackgroundDuringPresentation = false
        searchController.searchBar.placeholder = "Search your hackathons..."
        searchController.searchBar.searchBarStyle = .minimal
        searchController.searchBar.tintColor = UIColor(red: 0.33, green: 0.38, blue: 0.96, alpha: 1.0)
        
        // Style for dark background
        if let textField = searchController.searchBar.value(forKey: "searchField") as? UITextField {
            textField.textColor = .white
            textField.backgroundColor = UIColor(white: 1.0, alpha: 0.08)
            textField.attributedPlaceholder = NSAttributedString(
                string: "Search your hackathons...",
                attributes: [.foregroundColor: UIColor(white: 0.6, alpha: 1.0)]
            )
            if let leftView = textField.leftView as? UIImageView {
                leftView.tintColor = UIColor(white: 0.6, alpha: 1.0)
            }
        }
        
        navigationItem.searchController = searchController
        navigationItem.hidesSearchBarWhenScrolling = true
        definesPresentationContext = true
    }
    
    private func setupAddButton() {
        let config = UIImage.SymbolConfiguration(pointSize: 18, weight: .semibold)
        let plusImage = UIImage(systemName: "plus", withConfiguration: config)
        let addButton = UIBarButtonItem(image: plusImage, style: .plain, target: self, action: #selector(openCreateHackathon))
        addButton.tintColor = .white
        navigationItem.rightBarButtonItem = addButton
    }

    private func setupInlineFilterButton() {
        let config = UIImage.SymbolConfiguration(pointSize: 18, weight: .semibold)
        let image = UIImage(systemName: "line.3.horizontal.decrease.circle", withConfiguration: config)
        inlineFilterButton = UIButton(type: .system)
        inlineFilterButton.setImage(image, for: .normal)
        inlineFilterButton.tintColor = .white
        inlineFilterButton.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(inlineFilterButton)

        NSLayoutConstraint.activate([
            inlineFilterButton.centerYAnchor.constraint(equalTo: sectionHeaderLabel.centerYAnchor),
            inlineFilterButton.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -16),
            inlineFilterButton.widthAnchor.constraint(equalToConstant: 28),
            inlineFilterButton.heightAnchor.constraint(equalToConstant: 28)
        ])

        refreshInlineFilterButton()
    }

    private func refreshInlineFilterButton() {
        let isFiltered = activeFilter != .all
        let iconName = isFiltered
            ? "line.3.horizontal.decrease.circle.fill"
            : "line.3.horizontal.decrease.circle"
        let config = UIImage.SymbolConfiguration(pointSize: 18, weight: .semibold)
        let image = UIImage(systemName: iconName, withConfiguration: config)
        inlineFilterButton.setImage(image, for: .normal)
        inlineFilterButton.tintColor = isFiltered
            ? UIColor(red: 0.357, green: 0.388, blue: 0.918, alpha: 1.0)
            : .white

        let allAction = UIAction(
            title: "All",
            state: activeFilter == .all ? .on : .off
        ) { [weak self] _ in
            self?.activeFilter = .all
            self?.refreshInlineFilterButton()
            self?.applyFilterAndReload()
        }
        let upcomingAction = UIAction(
            title: "Upcoming",
            state: activeFilter == .upcoming ? .on : .off
        ) { [weak self] _ in
            self?.activeFilter = .upcoming
            self?.refreshInlineFilterButton()
            self?.applyFilterAndReload()
        }
        let ongoingAction = UIAction(
            title: "Ongoing",
            state: activeFilter == .ongoing ? .on : .off
        ) { [weak self] _ in
            self?.activeFilter = .ongoing
            self?.refreshInlineFilterButton()
            self?.applyFilterAndReload()
        }
        let pastAction = UIAction(
            title: "Past",
            state: activeFilter == .past ? .on : .off
        ) { [weak self] _ in
            self?.activeFilter = .past
            self?.refreshInlineFilterButton()
            self?.applyFilterAndReload()
        }

        let menu = UIMenu(title: "Filter Hackathons", children: [allAction, upcomingAction, ongoingAction, pastAction])
        inlineFilterButton.menu = menu
        inlineFilterButton.showsMenuAsPrimaryAction = true
    }
    
    private func setupTableView() {
        tableView.delegate = self
        tableView.dataSource = self
        tableView.prefetchDataSource = self
        tableView.backgroundColor = .clear
        tableView.separatorStyle = .none
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 120
        
        // Cell is already registered in storyboard with identifier "HackathonCardCell"
    }

    // MARK: - Data Loading
    private func loadHackathons() {
        Task {
            do {
                try await hackathonManager.fetchHackathonsFromSupabase()
            } catch {
                print("⚠️ OrganizerHome: Supabase fetch failed — showing cached data. Error: \(error)")
            }
            // Always refresh UI with whatever we have (from Supabase or local cache)
            await MainActor.run {
                guard let currentOrganization = OrganizationDataModel.shared.getCurrentOrganization() else {
                    organizerHackathons = []
                    displayedHackathons = []
                    applyFilterAndReload()
                    return
                }
                let allHackathons = hackathonManager.getAllHackathons()
                organizerHackathons = allHackathons.filter { $0.organizerId == currentOrganization.id }
                applyFilterAndReload()
            }
        }
    }

    private func applyFilterAndReload() {
        let now = Date()
        let query = searchQuery.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)

        let headerTitle: String
        switch activeFilter {
        case .all:      headerTitle = "All Hackathons"
        case .upcoming: headerTitle = "Upcoming Hackathons"
        case .ongoing:  headerTitle = "Ongoing Hackathons"
        case .past:     headerTitle = "Past Hackathons"
        }
        sectionHeaderLabel.text = headerTitle

        let searched = organizerHackathons.filter { hackathon in
            guard !query.isEmpty else { return true }
            return hackathon.name.lowercased().contains(query)
                || hackathon.tagline.lowercased().contains(query)
                || hackathon.description.lowercased().contains(query)
        }

        switch activeFilter {
        case .all:
            displayedHackathons = searched
        case .upcoming:
            displayedHackathons = searched.filter {
                $0.registrationStatus == .open || $0.registrationStatus == .closingSoon
            }
        case .ongoing:
            displayedHackathons = searched.filter {
                ($0.registrationStatus == .closed || $0.registrationStatus == .full)
                    && $0.dates.end >= now && !$0.isCompleted
            }
        case .past:
            displayedHackathons = searched.filter { $0.dates.end < now || $0.isCompleted }
        }

        displayedHackathons.sort { $0.dates.start < $1.dates.start }

        if displayedHackathons.isEmpty {
            if !query.isEmpty {
                emptyStateLabel.text = "No hackathons match \"\(searchQuery)\""
            } else {
                emptyStateLabel.text = "No \(activeFilter.rawValue.lowercased()) hackathons"
            }
            emptyStateLabel.isHidden = false
        } else {
            emptyStateLabel.isHidden = true
        }

        tableView.reloadData()
    }
    
    // MARK: - Actions
    @objc private func openCreateHackathon() {
        let storyboard = UIStoryboard(name: "CreateHackathon", bundle: nil)
        if let navController = storyboard.instantiateInitialViewController() as? UINavigationController {
            navController.modalPresentationStyle = .fullScreen
            present(navController, animated: true)
        } else if let createVC = storyboard.instantiateViewController(withIdentifier: "CreateHackathonViewController") as? CreateHackathonViewController {
            let nav = UINavigationController(rootViewController: createVC)
            nav.modalPresentationStyle = .fullScreen
            present(nav, animated: true)
        }
    }

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        guard segue.identifier == showHackathonDetailsSegueIdentifier else { return }

        let hackathonToShow: Hackathon?
        if let hackathon = sender as? Hackathon {
            hackathonToShow = hackathon
        } else if let indexPath = tableView.indexPathForSelectedRow {
            hackathonToShow = displayedHackathons[indexPath.row]
        } else {
            hackathonToShow = nil
        }

        let destination = (segue.destination as? UINavigationController)?.topViewController ?? segue.destination
        if let viewHackathonVC = destination as? ViewHackathonViewController {
            viewHackathonVC.hackathon = hackathonToShow
        }
    }
}

// MARK: - UITableViewDataSourcePrefetching
extension OrganizerHomeViewController: UITableViewDataSourcePrefetching {
    func tableView(_ tableView: UITableView, prefetchRowsAt indexPaths: [IndexPath]) {
        for indexPath in indexPaths {
            guard indexPath.row < displayedHackathons.count else { continue }
            let hackathon = displayedHackathons[indexPath.row]
            if let url = hackathon.bannerImage, url.hasPrefix("http") {
                UIImageView.prefetchBanner(urlString: url)
            }
        }
    }
}

// MARK: - UITableViewDelegate, UITableViewDataSource
extension OrganizerHomeViewController: UITableViewDelegate, UITableViewDataSource {
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return displayedHackathons.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: "HackathonCardCell", for: indexPath) as? HackathonCardCell else {
            return UITableViewCell()
        }
        
        let hackathon = displayedHackathons[indexPath.row]
        cell.configure(with: hackathon)
        
        return cell
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let hackathon = displayedHackathons[indexPath.row]
        performSegue(withIdentifier: showHackathonDetailsSegueIdentifier, sender: hackathon)
        tableView.deselectRow(at: indexPath, animated: true)
    }
}

// MARK: - UISearchResultsUpdating
extension OrganizerHomeViewController: UISearchResultsUpdating {
    func updateSearchResults(for searchController: UISearchController) {
        searchQuery = searchController.searchBar.text ?? ""
        applyFilterAndReload()
    }
}

//
//  MyHackathonViewController.swift
//  HackMate
//
//  Created by Aniket Singla on 22/11/25.
//

import UIKit

class MyHackathonViewController: UIViewController {
    
    // MARK: - Outlets
    @IBOutlet weak var tableView: UITableView!
    @IBOutlet weak var sectionSegmentedControl: UISegmentedControl!
    
    // MARK: - Properties
    private let hackathonManager = HackathonDataModel.shared
    private let teamManager = TeamDataModel.shared
    private var allHackathons: [Hackathon] = []
    private var myHackathons: [Hackathon] = []
    private var displayedHackathons: [Hackathon] = []
    /// 0=All, 1=Completed, 2=Going, 3=Upcoming
    private var selectedFilterIndex = 0
    private var searchQuery = ""
    
    private static let filterOptions = ["All", "Completed", "Going", "Upcoming"]
    private let searchController = UISearchController(searchResultsController: nil)
    
    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupFilterBarButton()
        setupSearchController()
        setupSegmentedControl()
        setupTableView()
        loadHackathons()
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        loadHackathons()
    }
    
    // MARK: - Setup
    private func setupUI() {
        view.backgroundColor = UIColor(red: 0.063, green: 0.067, blue: 0.114, alpha: 1.0)
        
        navigationItem.title = "Hackathon"
        navigationController?.navigationBar.prefersLargeTitles = true
        navigationController?.navigationBar.largeTitleTextAttributes = [.foregroundColor: UIColor.white]
        navigationController?.navigationBar.tintColor = .white
        
        navigationItem.backBarButtonItem = UIBarButtonItem(title: "", style: .plain, target: nil, action: nil)
    }
    
    private func setupSearchController() {
        searchController.searchResultsUpdater = self
        searchController.obscuresBackgroundDuringPresentation = false
        searchController.searchBar.placeholder = "Search hackathons..."
        searchController.searchBar.searchBarStyle = .minimal
        searchController.searchBar.tintColor = UIColor(red: 0.33, green: 0.38, blue: 0.96, alpha: 1.0)
        
        if let textField = searchController.searchBar.value(forKey: "searchField") as? UITextField {
            textField.textColor = .white
            textField.backgroundColor = UIColor(white: 1.0, alpha: 0.08)
            textField.attributedPlaceholder = NSAttributedString(
                string: "Search hackathons...",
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
    
    private func setupFilterBarButton() {
        let filterImage = UIImage(systemName: "line.3.horizontal.decrease.circle")
        let filterButton = UIBarButtonItem(
            image: filterImage,
            style: .plain,
            target: nil,
            action: nil
        )
        filterButton.tintColor = .white
        filterButton.menu = makeFilterMenu()
        navigationItem.leftBarButtonItem = filterButton
    }
    
    private func makeFilterMenu() -> UIMenu {
        let actions = Self.filterOptions.enumerated().map { index, title in
            UIAction(title: title, state: selectedFilterIndex == index ? .on : .off) { [weak self] _ in
                self?.selectedFilterIndex = index
                self?.navigationItem.leftBarButtonItem?.menu = self?.makeFilterMenu()
                self?.applyFilterAndReload()
            }
        }
        return UIMenu(title: "Filter", children: actions)
    }
    
    private func setupSegmentedControl() {
        sectionSegmentedControl.selectedSegmentIndex = 0
        
        if #available(iOS 13.0, *) {
            let normalAttributes: [NSAttributedString.Key: Any] = [
                .foregroundColor: UIColor.white
            ]
            sectionSegmentedControl.setTitleTextAttributes(normalAttributes, for: .normal)
            sectionSegmentedControl.setTitleTextAttributes(normalAttributes, for: .selected)
        }
    }
    
    private func setupTableView() {
        tableView.delegate = self
        tableView.dataSource = self
        tableView.backgroundColor = .clear
        tableView.separatorStyle = .none
        tableView.rowHeight = 200
        tableView.estimatedRowHeight = 200
    }
    
    // MARK: - Data Loading
    private func loadHackathons() {
        Task {
            do {
                try await hackathonManager.fetchHackathonsFromSupabase()
                try await teamManager.fetchTeamsFromSupabase()
            } catch {}
            await MainActor.run {
                allHackathons = hackathonManager.getAllHackathons()
                myHackathons = allHackathons.filter { teamManager.isCurrentUserRegistered(for: $0.id) }
                applyFilterAndReload()
            }
        }
    }
    
    private func applyFilterAndReload() {
        let now = Date()
        let isAllSection = sectionSegmentedControl.selectedSegmentIndex == 0
        let query = searchQuery.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        
        let source = isAllSection ? allHackathons : myHackathons
        
        var filtered = source.filter { hackathon in
            guard !query.isEmpty else { return true }
            return hackathon.name.lowercased().contains(query)
                || hackathon.tagline.lowercased().contains(query)
                || hackathon.description.lowercased().contains(query)
        }
        
        switch selectedFilterIndex {
        case 0: // All
            break
        case 1: // Completed
            filtered = filtered.filter { $0.dates.end < now }
        case 2: // Going
            filtered = filtered.filter { $0.dates.start <= now && $0.dates.end >= now }
        case 3: // Upcoming
            filtered = filtered.filter { $0.dates.start > now }
        default:
            break
        }
        
        displayedHackathons = filtered.sorted { $0.dates.start < $1.dates.start }
        tableView.reloadData()
    }
    
    // MARK: - Actions
    @IBAction func sectionSegmentedControlChanged(_ sender: UISegmentedControl) {
        applyFilterAndReload()
    }
    
    // MARK: - Navigation
    private func navigateToDetails(hackathon: Hackathon) {
        let homeStoryboard = UIStoryboard(name: "Home", bundle: nil)
        if let detailsVC = homeStoryboard.instantiateViewController(
            withIdentifier: "HackathonDetailsViewController"
        ) as? HackathonDetailsViewController {
            detailsVC.hackathon = hackathon
            navigationController?.pushViewController(detailsVC, animated: true)
        }
    }
}

// MARK: - UITableView DataSource & Delegate
extension MyHackathonViewController: UITableViewDataSource, UITableViewDelegate {
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return displayedHackathons.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(
            withIdentifier: "MyHackathonTableViewCell",
            for: indexPath
        ) as! MyHackathonTableViewCell
        
        let hackathon = displayedHackathons[indexPath.row]
        cell.configure(with: hackathon) { [weak self] in
            self?.navigateToDetails(hackathon: hackathon)
        }
        
        return cell
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let hackathon = displayedHackathons[indexPath.row]
        navigateToDetails(hackathon: hackathon)
    }
}

// MARK: - UISearchResultsUpdating
extension MyHackathonViewController: UISearchResultsUpdating {
    func updateSearchResults(for searchController: UISearchController) {
        searchQuery = searchController.searchBar.text ?? ""
        applyFilterAndReload()
    }
}

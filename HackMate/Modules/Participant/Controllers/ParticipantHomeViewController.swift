//
//  ParticipantHomeViewController.swift
//  HackMate
//
//  Created by Ankit Bansal on 21/11/25.
//

import UIKit

class ParticipantHomeViewController: UIViewController {
    
    // MARK: - Outlets
    @IBOutlet weak var scrollView: UIScrollView!
    @IBOutlet weak var categoryCollectionView: UICollectionView!
    @IBOutlet weak var trendingCollectionView: UICollectionView!
    @IBOutlet weak var upcomingTableView: UITableView!
    @IBOutlet weak var upcomingTableViewHeightConstraint: NSLayoutConstraint!
    
    // MARK: - Properties
    private let hackathonManager = HackathonDataModel.shared
    private var allHackathons: [Hackathon] = []
    private var filteredOngoingHackathons: [Hackathon] = []
    private var filteredUpcomingHackathons: [Hackathon] = []
    
    private let categories = ["All", "AI/ML", "Web Dev", "Design", "Blockchain", "Mobile", "IoT", "AR/VR"]
    /// Stores indices of selected category filters (excluding "All" at index 0).
    /// An empty set means "All" is selected.
    private var selectedCategoryIndices = Set<Int>()
    
    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupCollectionViews()
        setupTableView()
        loadHackathons()
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        loadHackathons()
        updateGreeting()
    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        updateTableViewHeight()
    }
    
    // MARK: - Setup
    private func setupUI() {
        view.backgroundColor = UIColor(red: 0.063, green: 0.067, blue: 0.114, alpha: 1.0)
        
        // Set default navigation title
        navigationItem.title = "Home"
        navigationController?.navigationBar.prefersLargeTitles = true
        
        // Hide navigation bar back button text
        navigationItem.backBarButtonItem = UIBarButtonItem(title: "", style: .plain, target: nil, action: nil)
    }
    
    private func updateGreeting() {
        Task {
            if let userInfo = await SupabaseManager.shared.currentUserInfo() {
                let nameParts = userInfo.fullName.split(separator: " ")
                let firstName = nameParts.first.map(String.init) ?? userInfo.username
                let greeting = firstName.isEmpty ? "Hi!" : "Hi, \(firstName)"
                await MainActor.run {
                    self.navigationItem.title = greeting
                }
            }
        }
    }
    
    private func setupCollectionViews() {
        // Category Collection View
        categoryCollectionView.delegate = self
        categoryCollectionView.dataSource = self
        categoryCollectionView.backgroundColor = .clear
        categoryCollectionView.showsHorizontalScrollIndicator = false
        categoryCollectionView.allowsSelection = false // Disable UIKit selection to prevent interference
        
        let categoryLayout = UICollectionViewFlowLayout()
        categoryLayout.scrollDirection = .horizontal
        categoryLayout.minimumInteritemSpacing = 12
        categoryLayout.minimumLineSpacing = 12
        categoryLayout.estimatedItemSize = UICollectionViewFlowLayout.automaticSize
        categoryLayout.sectionInset = UIEdgeInsets(top: 0, left: 20, bottom: 0, right: 20)
        categoryCollectionView.collectionViewLayout = categoryLayout
        
        // Trending Collection View
        trendingCollectionView.delegate = self
        trendingCollectionView.dataSource = self
        trendingCollectionView.prefetchDataSource = self
        trendingCollectionView.backgroundColor = .clear
        trendingCollectionView.showsHorizontalScrollIndicator = false
        
        let trendingLayout = UICollectionViewFlowLayout()
        trendingLayout.scrollDirection = .horizontal
        trendingLayout.minimumInteritemSpacing = 16
        trendingLayout.minimumLineSpacing = 16
        trendingLayout.itemSize = CGSize(width: 360, height: 300)
        trendingLayout.sectionInset = UIEdgeInsets(top: 0, left: 20, bottom: 0, right: 20)
        trendingCollectionView.collectionViewLayout = trendingLayout
    }
    
    private func setupTableView() {
        upcomingTableView.delegate = self
        upcomingTableView.dataSource = self
        upcomingTableView.prefetchDataSource = self
        upcomingTableView.backgroundColor = .clear
        upcomingTableView.separatorStyle = .none
        upcomingTableView.isScrollEnabled = false
        upcomingTableView.rowHeight = 175
        upcomingTableView.estimatedRowHeight = 175
    }
    
    // MARK: - Data Loading
    private func loadHackathons() {
        Task {
            do {
                async let fetchHackathons: () = hackathonManager.fetchHackathonsFromSupabase()
                async let fetchTeams: () = TeamDataModel.shared.fetchTeamsFromSupabase()
                
                _ = try await (fetchHackathons, fetchTeams)
                
                await MainActor.run {
                    allHackathons = hackathonManager.getAllHackathons()
                    filterHackathons()
                }
            } catch {
                await MainActor.run {
                    allHackathons = hackathonManager.getAllHackathons()
                    filterHackathons()
                }
            }
        }
    }
    
    private func filterHackathons() {
        let now = Date()
        
        if selectedCategoryIndices.isEmpty {
            // "All" is selected — apply only text search
            // Ongoing: hackathon has started AND registration is closed (no new sign-ups)
            filteredOngoingHackathons = allHackathons.filter {
                let hasStarted = $0.dates.start <= now && $0.dates.end >= now
                let regClosed = $0.registrationStatus == .closed || $0.registrationStatus == .full
                return hasStarted && regClosed
            }
            // Upcoming: hackathon hasn't started yet AND registration is still open
            filteredUpcomingHackathons = allHackathons.filter {
                let notStarted = $0.dates.start > now
                let regOpen = $0.registrationStatus != .closed && $0.registrationStatus != .full
                return notStarted && regOpen
            }
        } else {
            let searchTerms = selectedCategoryIndices.map { categories[$0].lowercased() }
            
            filteredOngoingHackathons = allHackathons.filter { hackathon in
                let hasStarted = hackathon.dates.start <= now && hackathon.dates.end >= now
                let regClosed = hackathon.registrationStatus == .closed || hackathon.registrationStatus == .full
                guard hasStarted && regClosed else { return false }
                return searchTerms.contains { matchesCategory(hackathon: hackathon, searchTerm: $0) }
            }
            filteredUpcomingHackathons = allHackathons.filter { hackathon in
                let notStarted = hackathon.dates.start > now
                let regOpen = hackathon.registrationStatus != .closed && hackathon.registrationStatus != .full
                guard notStarted && regOpen else { return false }
                return searchTerms.contains { matchesCategory(hackathon: hackathon, searchTerm: $0) }
            }
        }
        
        trendingCollectionView.reloadData()
        upcomingTableView.reloadData()
        updateTableViewHeight()
    }
    
    /// Checks if a hackathon matches the given category search term
    /// by searching against categories array, name, tagline, description, and type
    private func matchesCategory(hackathon: Hackathon, searchTerm: String) -> Bool {
        // Only match against the categories array
        guard let categories = hackathon.categories else { return false }
        return categories.contains { $0.lowercased() == searchTerm }
    }
    
    private func updateTableViewHeight() {
        upcomingTableView.layoutIfNeeded()
        upcomingTableViewHeightConstraint.constant = upcomingTableView.contentSize.height
    }
    
    // MARK: - Navigation
    override func shouldPerformSegue(withIdentifier identifier: String, sender: Any?) -> Bool {
        if identifier == "ShowProfile" && SessionState.shared.isGuest {
            AuthGate.requireAuth(from: self)
            return false
        }
        return true
    }
    
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if segue.identifier == "ShowHackathonDetails",
           let destinationVC = segue.destination as? HackathonDetailsViewController,
           let hackathon = sender as? Hackathon {
            destinationVC.hackathon = hackathon
        }
    }
}

// MARK: - UICollectionView DataSource & Delegate
extension ParticipantHomeViewController: UICollectionViewDataSource, UICollectionViewDelegate {
    
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        if collectionView == categoryCollectionView {
            return categories.count
        } else if collectionView == trendingCollectionView {
            return filteredOngoingHackathons.count
        }
        return 0
    }
    
    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        if collectionView == categoryCollectionView {
            let cell = collectionView.dequeueReusableCell(
                withReuseIdentifier: "CategoryFilterCell",
                for: indexPath
            ) as! CategoryFilterCell
            
            let category = categories[indexPath.item]
            let isSelected: Bool
            
            if indexPath.item == 0 {
                // "All" is selected when no specific filters are active
                isSelected = selectedCategoryIndices.isEmpty
            } else {
                isSelected = selectedCategoryIndices.contains(indexPath.item)
            }
            
            // Pass tap handler directly to cell for immediate response
            cell.configure(with: category, isSelected: isSelected) { [weak self] in
                guard let self = self else { return }
                
                if indexPath.item == 0 {
                    // Tapped "All" — clear all specific filters
                    self.selectedCategoryIndices.removeAll()
                } else {
                    // Toggle specific filter
                    if self.selectedCategoryIndices.contains(indexPath.item) {
                        // Deselect this filter
                        self.selectedCategoryIndices.remove(indexPath.item)
                    } else {
                        // Select this filter (automatically deselects "All")
                        self.selectedCategoryIndices.insert(indexPath.item)
                    }
                }
                
                self.categoryCollectionView.reloadData()
                self.filterHackathons()
            }
            
            return cell
        } else if collectionView == trendingCollectionView {
            let cell = collectionView.dequeueReusableCell(
                withReuseIdentifier: "TrendingHackathonCell",
                for: indexPath
            ) as! TrendingHackathonCell
            
            let hackathon = filteredOngoingHackathons[indexPath.item]
            let isRegistered = TeamDataModel.shared.isCurrentUserRegistered(for: hackathon.id)
            cell.configure(with: hackathon, isRegistered: isRegistered) { [weak self] in
                self?.performSegue(withIdentifier: "ShowHackathonDetails", sender: hackathon)
            }
            
            return cell
        }
        
        return UICollectionViewCell()
    }
    
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        if collectionView == trendingCollectionView {
            let hackathon = filteredOngoingHackathons[indexPath.item]
            performSegue(withIdentifier: "ShowHackathonDetails", sender: hackathon)
        }
    }
}

// MARK: - UITableView DataSource & Delegate
extension ParticipantHomeViewController: UITableViewDataSource, UITableViewDelegate {
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return filteredUpcomingHackathons.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(
            withIdentifier: "UpcomingHackathonCell",
            for: indexPath
        ) as! UpcomingHackathonCell
        
        let hackathon = filteredUpcomingHackathons[indexPath.row]
        let isRegistered = TeamDataModel.shared.isCurrentUserRegistered(for: hackathon.id)
        cell.configure(with: hackathon, isRegistered: isRegistered)
        
        return cell
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let hackathon = filteredUpcomingHackathons[indexPath.row]
        performSegue(withIdentifier: "ShowHackathonDetails", sender: hackathon)
    }
}

// MARK: - UITableViewDataSourcePrefetching
extension ParticipantHomeViewController: UITableViewDataSourcePrefetching {
    func tableView(_ tableView: UITableView, prefetchRowsAt indexPaths: [IndexPath]) {
        for indexPath in indexPaths {
            guard indexPath.row < filteredUpcomingHackathons.count else { continue }
            if let url = filteredUpcomingHackathons[indexPath.row].bannerImage, url.hasPrefix("http") {
                UIImageView.prefetchBanner(urlString: url)
            }
        }
    }
}

// MARK: - UICollectionViewDataSourcePrefetching
extension ParticipantHomeViewController: UICollectionViewDataSourcePrefetching {
    func collectionView(_ collectionView: UICollectionView, prefetchItemsAt indexPaths: [IndexPath]) {
        guard collectionView == trendingCollectionView else { return }
        for indexPath in indexPaths {
            guard indexPath.item < filteredOngoingHackathons.count else { continue }
            if let url = filteredOngoingHackathons[indexPath.item].bannerImage, url.hasPrefix("http") {
                UIImageView.prefetchBanner(urlString: url)
            }
        }
    }
}

// MARK: - Custom TabBarController for Participants
class UserTabBarController: UITabBarController, UITabBarControllerDelegate {
    override func viewDidLoad() {
        super.viewDidLoad()
        
        delegate = self
        
        // Hide the Teams tab (at index 3) if the user is a guest
        // We know it's at index 3: Home (0), Hackathon (1), Notification (2), Teams (3)
        if SessionState.shared.isGuest {
            if var viewControllers = self.viewControllers, viewControllers.count > 3 {
                viewControllers.remove(at: 3)
                self.viewControllers = viewControllers
            }
        }
    }
    
    func tabBarController(_ tabBarController: UITabBarController, shouldSelect viewController: UIViewController) -> Bool {
        guard SessionState.shared.isGuest else { return true }
        
        let targetVC: UIViewController
        if let nav = viewController as? UINavigationController {
            targetVC = nav.viewControllers.first ?? nav
        } else {
            targetVC = viewController
        }
        
        if targetVC is ProfileViewController {
            AuthGate.requireAuth(from: self) { [weak self] in
                self?.selectedViewController = viewController
            }
            return false
        }
        
        return true
    }
}


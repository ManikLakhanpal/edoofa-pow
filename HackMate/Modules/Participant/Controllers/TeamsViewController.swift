//
//  TeamsViewController.swift
//  HackMate
//
//  Created by Aniket Singla on 15/12/25.
//

import UIKit

class TeamsViewController: UIViewController {
    
    // MARK: - IBOutlets
    @IBOutlet weak var segmentedControl: UISegmentedControl!
    @IBOutlet weak var subtitleLabel: UILabel!
    @IBOutlet weak var tableView: UITableView!
    
    // MARK: - Properties
    private var allTeams: [Team] = []
    private var filteredTeams: [Team] = []
    private var teamHackathons: [UUID: Hackathon] = [:] // Cache hackathons by ID
    
    private enum SegmentIndex: Int {
        case current = 0
        case past = 1
    }
    
    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupTableView()
        loadTeams()
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        // Reload teams in case data changed
        loadTeams()
    }
    
    // MARK: - Setup
    private func setupUI() {
        // Navigation bar styling - large title with white text
        navigationController?.navigationBar.prefersLargeTitles = true
        navigationItem.largeTitleDisplayMode = .always
        
        // Configure navigation bar appearance
        let appearance = UINavigationBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = UIColor(red: 0.071, green: 0.071, blue: 0.129, alpha: 1.0)
        appearance.titleTextAttributes = [.foregroundColor: UIColor.white]
        appearance.largeTitleTextAttributes = [.foregroundColor: UIColor.white]
        
        navigationController?.navigationBar.standardAppearance = appearance
        navigationController?.navigationBar.scrollEdgeAppearance = appearance
        navigationController?.navigationBar.tintColor = UIColor(red: 0.33, green: 0.38, blue: 0.96, alpha: 1.0)
        
        // Background color #121221
        view.backgroundColor = UIColor(red: 0.071, green: 0.071, blue: 0.129, alpha: 1.0)
        
        // Segmented control styling
        segmentedControl.selectedSegmentTintColor = UIColor(red: 0.33, green: 0.38, blue: 0.96, alpha: 1.0)
        segmentedControl.setTitleTextAttributes([.foregroundColor: UIColor.white], for: .selected)
        segmentedControl.setTitleTextAttributes([.foregroundColor: UIColor.lightGray], for: .normal)
        
        // Subtitle styling
        subtitleLabel.textColor = UIColor(red: 0.60, green: 0.60, blue: 0.60, alpha: 1.0)
    }
    
    private func setupTableView() {
        guard tableView != nil else {
            print("⚠️ TeamsViewController: tableView outlet is nil!")
            return
        }
        tableView.delegate = self
        tableView.dataSource = self
        tableView.register(TeamTableViewCell.self, forCellReuseIdentifier: "TeamTableViewCell")
        tableView.backgroundColor = .clear
        tableView.separatorStyle = .none
        // Use a fixed row height that matches the storyboard prototype cell.
        // `automaticDimension` can collapse to ~0 if any vertical constraints are ambiguous.
        tableView.rowHeight = 110
        tableView.estimatedRowHeight = 110
    }
    
    // MARK: - Data Loading
    private func loadTeams() {
        Task {
            // Ensure hackathons are loaded first so we can filter teams by current/past
            if HackathonDataModel.shared.getAllHackathons().isEmpty {
                do {
                    try await HackathonDataModel.shared.fetchHackathonsFromSupabase()
                } catch {
                    print("Failed to pre-fetch hackathons: \(error)")
                }
            }
            
            do {
                try await TeamDataModel.shared.fetchTeamsFromSupabase()
                let teams = TeamDataModel.shared.getAllTeams()
                await MainActor.run {
                    self.allTeams = teams
                    self.teamHackathons.removeAll()
                    for team in self.allTeams {
                        if let hackathonId = team.hackathonId,
                           let hackathon = HackathonDataModel.shared.getHackathon(by: hackathonId) {
                            self.teamHackathons[hackathonId] = hackathon
                        }
                    }
                    self.filterTeams()
                }
            } catch {
                print("Failed to fetch teams: \(error)")
                await MainActor.run {
                    self.allTeams = []
                    self.teamHackathons.removeAll() // Clear hackathon cache if teams fail to load
                    self.filterTeams()
                }
            }
        }
    }
    
    private func filterTeams() {
        let selectedIndex = SegmentIndex(rawValue: segmentedControl.selectedSegmentIndex) ?? .current
        let now = Date()
        
        switch selectedIndex {
        case .current:
            filteredTeams = allTeams.filter { team in
                // Teams without hackathons always show in current
                guard let hackathonId = team.hackathonId,
                      let hackathon = teamHackathons[hackathonId] else {
                    return true
                }
                // Current = hackathon hasn't ended yet
                return hackathon.dates.end >= now
            }
            subtitleLabel.text = "Teams you're currently part of"
            
        case .past:
            filteredTeams = allTeams.filter { team in
                // Teams without hackathons don't show in past
                guard let hackathonId = team.hackathonId,
                      let hackathon = teamHackathons[hackathonId] else {
                    return false
                }
                // Past = hackathon has ended
                return hackathon.dates.end < now
            }
            subtitleLabel.text = "Teams from previous hackathons"
        }
        
        tableView.reloadData()
    }
    
    private func getTeamStatus(for team: Team) -> TeamStatus {
        guard let hackathonId = team.hackathonId,
              let hackathon = teamHackathons[hackathonId] else {
            // Teams without hackathons are considered ongoing
            return .ongoing
        }
        
        let now = Date()
        
        if hackathon.dates.start > now {
            return .upcoming
        } else if hackathon.dates.end >= now {
            return .ongoing
        } else {
            return .completed
        }
    }
    
    // MARK: - Actions
    @IBAction func segmentedControlChanged(_ sender: UISegmentedControl) {
        filterTeams()
    }
}

// MARK: - CreateTeamSheetDelegate
extension TeamsViewController: CreateTeamSheetDelegate {
    func didCreateTeam(_ team: Team) {
        // Reload teams after creation
        loadTeams()
    }
}

// MARK: - UITableViewDataSource
extension TeamsViewController: UITableViewDataSource {
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return filteredTeams.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(
            withIdentifier: "TeamTableViewCell",
            for: indexPath
        ) as? TeamTableViewCell else {
            return UITableViewCell()
        }
        
        let team = filteredTeams[indexPath.row]
        let hackathon = team.hackathonId != nil ? teamHackathons[team.hackathonId!] : nil
        let status = getTeamStatus(for: team)
        
        cell.configure(with: team, hackathon: hackathon, status: status)
        
        return cell
    }
}

// MARK: - UITableViewDelegate
extension TeamsViewController: UITableViewDelegate {
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        performSegue(withIdentifier: "ShowTeamDetails", sender: indexPath)
    }
    
    // MARK: - Navigation
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if segue.identifier == "ShowTeamDetails" {
            if let destination = segue.destination as? ViewTeamInTeamsViewController,
               let indexPath = sender as? IndexPath {
                let team = filteredTeams[indexPath.row]
                let hackathon = team.hackathonId != nil ? teamHackathons[team.hackathonId!] : nil
                
                destination.team = team
                destination.hackathon = hackathon
                
                destination.onTeamLeft = { [weak self] in
                    self?.navigationController?.popViewController(animated: true)
                    self?.loadTeams() // Refresh list since team was deleted/left
                }
            }
        } else if segue.identifier == "ShowCreateTeam" {
            if let navController = segue.destination as? UINavigationController,
               let createTeamVC = navController.viewControllers.first as? CreateTeamSheetViewController {
                createTeamVC.delegate = self
                
                // Configure as sheet
                if let sheet = navController.sheetPresentationController {
                    sheet.detents = [.large()]
                    sheet.prefersGrabberVisible = true
                    sheet.preferredCornerRadius = 20
                }
            }
        }
    }
}

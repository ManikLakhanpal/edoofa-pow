//
//  FindTeamViewController.swift
//  HackMate
//
//  Created Aniket Singla on 20/11/25.
//

import UIKit

class FindTeamViewController: UIViewController {
    
    // MARK: - Outlets
    @IBOutlet weak var segmentedControl: UISegmentedControl!
    @IBOutlet weak var subtitleLabel: UILabel!
    @IBOutlet weak var tableView: UITableView!
    
    // MARK: - Properties
    private var teams: [TeamDisplayModel] = []
    var hackathonId: UUID? // Set this when navigating from hackathon details
    
    // Segment indices
    private enum TeamSegment: Int {
        case yourTeams = 0
        case others = 1
    }
    
    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupTableView()
        observeRegistrationCompleted()
        loadTeams()
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        loadTeams()
    }
    
    // MARK: - Setup
    private func setupUI() {
        // Navigation bar styling
        navigationController?.navigationBar.prefersLargeTitles = false
        navigationController?.navigationBar.tintColor = .white
        
        // Add + button to create a team
        let addButton = UIBarButtonItem(
            image: UIImage(systemName: "plus"),
            style: .plain,
            target: self,
            action: #selector(createTeamTapped)
        )
        addButton.tintColor = .white
        navigationItem.rightBarButtonItem = addButton
        
        // Set background color
        view.backgroundColor = UIColor(red: 0.063, green: 0.067, blue: 0.114, alpha: 1.0)
        
        // Configure segmented control
        segmentedControl.selectedSegmentIndex = 0
        
        // Make segment text white in both states
        segmentedControl.setTitleTextAttributes(
            [.foregroundColor: UIColor.white, .font: UIFont.systemFont(ofSize: 14, weight: .medium)],
            for: .normal
        )
        segmentedControl.setTitleTextAttributes(
            [.foregroundColor: UIColor.white, .font: UIFont.systemFont(ofSize: 14, weight: .semibold)],
            for: .selected
        )
        
        updateSubtitle()
    }
    
    private func setupTableView() {
        tableView.delegate = self
        tableView.dataSource = self
        tableView.backgroundColor = .clear
        tableView.separatorStyle = .none
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 120
        tableView.showsVerticalScrollIndicator = true
    }

    private func observeRegistrationCompleted() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleRegistrationCompleted(_:)),
            name: .hackathonRegistrationCompleted,
            object: nil
        )
    }

    @objc private func handleRegistrationCompleted(_ notification: Notification) {
        guard let hackathonId = notification.userInfo?["hackathonId"] as? UUID else { return }
        // Only react if this FindTeam screen is for the same hackathon.
        guard hackathonId == self.hackathonId else { return }
        navigationController?.popViewController(animated: true)
    }
    
    
    private func loadTeams() {
        guard let currentUser = UserDataModel.shared.getCurrentUser() else {
            teams = []
            tableView.reloadData()
            return
        }
        
        let selectedSegment = TeamSegment(rawValue: segmentedControl.selectedSegmentIndex) ?? .yourTeams
        let allTeams: [Team]
        
        switch selectedSegment {
        case .yourTeams:
            // Get teams created by user that have NO hackathon
            let userTeams = TeamDataModel.shared.getTeams(forUser: currentUser.id)
            allTeams = userTeams.filter { team in
                team.hackathonId == nil && team.leaderId == currentUser.id
            }
            
        case .others:
            // Get teams WITH hackathons that user is NOT already in
            let userTeamIds = Set(TeamDataModel.shared.getTeams(forUser: currentUser.id).map { $0.id })
            allTeams = TeamDataModel.shared.getAllTeams().filter { team in
                team.hackathonId != nil && !userTeamIds.contains(team.id)
            }
        }
        
        // Convert to display models
        teams = allTeams.map { team in
            let hackathon = team.hackathonId != nil ? HackathonDataModel.shared.getHackathon(by: team.hackathonId!) : nil
            let memberCount = TeamMemberDataModel.shared.getMembers(forTeam: team.id).count
            let maxMembers = hackathon?.teamSize ?? 4
            
            // Get category from hackathon type or name
            let category = getCategoryFromHackathon(hackathon)
            
            return TeamDisplayModel(
                id: team.id,
                category: category,
                name: team.name,
                currentMembers: memberCount,
                maxMembers: maxMembers,
                imageName: team.teamIcon ?? "findteam1",
                hackathonId: team.hackathonId
            )
        }
        
        tableView.reloadData()
    }
    
    private func updateSubtitle() {
        let selectedSegment = TeamSegment(rawValue: segmentedControl.selectedSegmentIndex) ?? .yourTeams
        
        switch selectedSegment {
        case .yourTeams:
            subtitleLabel.text = "Teams you created without a hackathon"
        case .others:
            subtitleLabel.text = "Teams registered for hackathons"
        }
    }
    
    // MARK: - Actions
    @IBAction func segmentedControlChanged(_ sender: UISegmentedControl) {
        updateSubtitle()
        loadTeams()
    }
    
    @objc private func createTeamTapped() {
        AuthGate.requireAuth(from: self) { [weak self] in
            guard let self = self else { return }
            let teamsStoryboard = UIStoryboard(name: "Teams", bundle: nil)
            guard let createVC = teamsStoryboard.instantiateViewController(withIdentifier: "CreateTeamSheetViewController") as? CreateTeamSheetViewController else { return }
            createVC.delegate = self
            createVC.preselectedHackathonId = self.hackathonId
            let nav = UINavigationController(rootViewController: createVC)
            nav.modalPresentationStyle = .formSheet
            self.present(nav, animated: true)
        }
    }
    
    private func getCategoryFromHackathon(_ hackathon: Hackathon?) -> String {
        guard let hackathon = hackathon else { return "General" }
        
        let name = hackathon.name.lowercased()
        if name.contains("ai") || name.contains("machine") || name.contains("neural") {
            return "AI"
        } else if name.contains("web") || name.contains("frontend") || name.contains("backend") {
            return "Web Dev"
        } else if name.contains("mobile") || name.contains("ios") || name.contains("android") {
            return "Mobile"
        } else if name.contains("design") || name.contains("ux") || name.contains("ui") {
            return "Design"
        } else if name.contains("blockchain") || name.contains("web3") || name.contains("crypto") {
            return "Blockchain"
        } else if name.contains("cloud") {
            return "Cloud"
        } else if name.contains("ar") || name.contains("vr") || name.contains("xr") {
            return "AR/VR"
        }
        return "General"
    }
}

// MARK: - CreateTeamSheetDelegate
extension FindTeamViewController: CreateTeamSheetDelegate {
    func didCreateTeam(_ team: Team) {
        // Refresh the teams list after creation
        loadTeams()
    }
}

// MARK: - UITableViewDelegate, UITableViewDataSource
extension FindTeamViewController: UITableViewDelegate, UITableViewDataSource {
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return teams.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: "TeamCell", for: indexPath) as? TeamCell else {
            return UITableViewCell()
        }
        
        let team = teams[indexPath.row]
        cell.configure(with: team)
        
        return cell
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        // Segue will handle navigation automatically
    }
    
    // MARK: - Navigation
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if segue.identifier == "ShowTeamDetailsSegue",
           let indexPath = tableView.indexPathForSelectedRow,
           let detailsVC = segue.destination as? JoinTeamViewController {
            
            let team = teams[indexPath.row]
            detailsVC.teamData = TeamDisplayData(
                id: team.id,
                name: team.name,
                category: team.category,
                currentMembers: team.currentMembers,
                maxMembers: team.maxMembers,
                hackathonId: team.hackathonId
            )
            // Pass the hackathon context so the user can register their existing team
            detailsVC.contextHackathonId = hackathonId
        }
    }
}

// MARK: - TeamDisplayModel
struct TeamDisplayModel {
    let id: UUID
    let category: String
    let name: String
    let currentMembers: Int
    let maxMembers: Int
    let imageName: String
    let hackathonId: UUID?
    
    var memberCountText: String {
        return "\(currentMembers) / \(maxMembers) Members"
    }
}

// MARK: - TeamCell
class TeamCell: UITableViewCell {
    
    // MARK: - Outlets (these need to be connected in storyboard)
    @IBOutlet weak var containerView: UIView!
    @IBOutlet weak var categoryLabel: UILabel!
    @IBOutlet weak var teamNameLabel: UILabel!
    @IBOutlet weak var memberCountLabel: UILabel!
    @IBOutlet weak var teamImageView: UIImageView!
    
    // MARK: - Lifecycle
    override func awakeFromNib() {
        super.awakeFromNib()
        setupUI()
    }
    
    override func prepareForReuse() {
        super.prepareForReuse()
        categoryLabel.text = nil
        teamNameLabel.text = nil
        memberCountLabel.text = nil
        teamImageView.image = nil
    }
    
    // MARK: - Setup
    private func setupUI() {
        // Cell background
        backgroundColor = .clear
        contentView.backgroundColor = .clear
        selectionStyle = .none

    }
    
    // MARK: - Configuration
    func configure(with team: TeamDisplayModel) {
        categoryLabel.text = team.category
        teamNameLabel.text = team.name
        memberCountLabel.text = team.memberCountText
        // Support both Supabase URL and asset name; show shimmer while fetching
        teamImageView.loadImage(from: team.imageName, placeholder: UIImage(named: "findteam1"))
    }
}

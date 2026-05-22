//
//  HackathonTeamsViewController.swift
//  HackMate
//
//  Created by Manik Lakhanpal on 17/12/25.
//

import UIKit
import XLPagerTabStrip

class HackathonTeamsViewController: UIViewController, IndicatorInfoProvider {
    
    // MARK: - Properties
    private var hackathonId: UUID?
    private var embeddedTeamVC: ViewTeamInTeamsViewController?
    
    // MARK: - UI Elements
    private let emptyStateLabel = UILabel()
    
    // MARK: - Init
    init(hackathonId: UUID) {
        self.hackathonId = hackathonId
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
        loadTeams()
    }
    
    // MARK: - Setup
    private func setupUI() {
        view.addSubview(emptyStateLabel)
        emptyStateLabel.translatesAutoresizingMaskIntoConstraints = false
        emptyStateLabel.text = "You are not in a team for this hackathon."
        emptyStateLabel.textColor = UIColor(white: 0.6, alpha: 1.0)
        emptyStateLabel.font = .systemFont(ofSize: 16)
        emptyStateLabel.textAlignment = .center
        emptyStateLabel.numberOfLines = 0
        emptyStateLabel.isHidden = true
        
        NSLayoutConstraint.activate([
            emptyStateLabel.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            emptyStateLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            emptyStateLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
        ])
    }
    
    // MARK: - Data Loading
    private func loadTeams() {
        guard let hackathonId = hackathonId else { return }
        
        // Remove any previously embedded child VC
        embeddedTeamVC?.willMove(toParent: nil)
        embeddedTeamVC?.view.removeFromSuperview()
        embeddedTeamVC?.removeFromParent()
        embeddedTeamVC = nil
        
        let hackathon = HackathonDataModel.shared.getHackathon(by: hackathonId)
        
        if let myTeam = TeamDataModel.shared.currentUserTeam(for: hackathonId) {
            emptyStateLabel.isHidden = true
            
            let storyboard = UIStoryboard(name: "Teams", bundle: nil)
            guard let teamVC = storyboard.instantiateViewController(
                withIdentifier: "ViewTeamInTeamsViewController"
            ) as? ViewTeamInTeamsViewController else { return }
            
        teamVC.team = myTeam
        teamVC.hackathon = hackathon
        teamVC.onTeamLeft = { [weak self] in
            self?.loadTeams()
        }
        
        addChild(teamVC)
            teamVC.view.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(teamVC.view)
            NSLayoutConstraint.activate([
                teamVC.view.topAnchor.constraint(equalTo: view.topAnchor),
                teamVC.view.bottomAnchor.constraint(equalTo: view.bottomAnchor),
                teamVC.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
                teamVC.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            ])
            teamVC.didMove(toParent: self)
            embeddedTeamVC = teamVC
        } else {
            emptyStateLabel.isHidden = false
        }
    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        // Report height for dynamic container sizing (empty state)
        if embeddedTeamVC == nil {
            let height: CGFloat = 120
            NotificationCenter.default.post(
                name: .hackathonTabContentHeightDidChange,
                object: nil,
                userInfo: ["height": height, "viewController": self]
            )
        }
    }
    
    // MARK: - IndicatorInfoProvider
    func indicatorInfo(for pagerTabStripController: PagerTabStripViewController) -> IndicatorInfo {
        guard let hackathonId = hackathonId,
              TeamDataModel.shared.isCurrentUserRegistered(for: hackathonId) else {
            return IndicatorInfo(title: "Teams")
        }
        return IndicatorInfo(title: "My Team")
    }
}

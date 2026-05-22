//
//  ProfileViewController.swift
//  HackMate
//
//  Created by Ankit Bansal on 19/11/25.
//

import UIKit

class ProfileViewController: UIViewController {
    
    // MARK: - Outlets
    @IBOutlet weak var scrollView: UIScrollView!
    @IBOutlet weak var profileImageView: UIImageView!
    @IBOutlet weak var fullNameLabel: UILabel!
    @IBOutlet weak var usernameLabel: UILabel!
    @IBOutlet weak var bioLabel: UILabel!
    
    // Stats outlets
    @IBOutlet weak var hackathonsCountLabel: UILabel!
    @IBOutlet weak var teamsCountLabel: UILabel!
    @IBOutlet weak var projectsCountLabel: UILabel!
    
    // Sections
    @IBOutlet weak var skillsSection: UIView!
    @IBOutlet weak var skillsCollectionView: UICollectionView!
    
    @IBOutlet weak var socialLinksSection: UIView!
    @IBOutlet weak var socialLinksTableView: UITableView!
    
    @IBOutlet weak var teamsSection: UIView!
    @IBOutlet weak var teamNameLabel: UILabel!
    @IBOutlet weak var teamSubtitleLabel: UILabel!

    // Guest placeholder
    private var guestContainerView: UIStackView?
    private var signInButton: UIButton?
    
    // MARK: - Properties
    private var currentUser: User?
    private var userSkills: [String] = []
    private var socialLinks: [(title: String, url: String)] = []
    
    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        loadAppropriateState()
        setupCollectionView()
        setupTableView()
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        loadAppropriateState()
    }
    
    // MARK: - Setup
    private func setupUI() {
        // Navigation bar
        navigationController?.navigationBar.prefersLargeTitles = true
        navigationController?.navigationBar.largeTitleTextAttributes = [.foregroundColor: UIColor.white]
        
        
        // Profile image
        profileImageView.layer.cornerRadius = 80  // 160/2
        profileImageView.clipsToBounds = true
        profileImageView.contentMode = .scaleAspectFill
        profileImageView.backgroundColor = UIColor(white: 0.2, alpha: 1.0)
        
        // Set default profile icon
        if let defaultImage = UIImage(systemName: "person.circle.fill") {
            profileImageView.image = defaultImage
            profileImageView.tintColor = UIColor(white: 0.5, alpha: 1.0)
        }
        
        // Labels
        fullNameLabel.textColor = .white
        fullNameLabel.font = UIFont.systemFont(ofSize: 24, weight: .bold)
        
        usernameLabel.textColor = UIColor(white: 0.7, alpha: 1.0)
        usernameLabel.font = UIFont.systemFont(ofSize: 17, weight: .regular)
        
        bioLabel.textColor = UIColor(white: 0.8, alpha: 1.0)
        bioLabel.font = UIFont.systemFont(ofSize: 15, weight: .regular)
        bioLabel.numberOfLines = 0
        
        // Stats labels
        styleStatsLabel(hackathonsCountLabel)
        styleStatsLabel(teamsCountLabel)
        styleStatsLabel(projectsCountLabel)
        
        setupEmptyStates()
    }
    
    private func setupEmptyStates() {
        // Skills default empty state
        let skillsEmptyTag = 901
        if skillsSection.viewWithTag(skillsEmptyTag) == nil {
            skillsCollectionView.isHidden = true
            if let hc = skillsCollectionView.constraints.first(where: { $0.firstAttribute == .height }) {
                hc.constant = 8
            }
            let emptyLabel = UILabel()
            emptyLabel.tag = skillsEmptyTag
            emptyLabel.text = "No skills added"
            emptyLabel.textColor = UIColor(white: 0.5, alpha: 1.0)
            emptyLabel.font = UIFont.systemFont(ofSize: 15, weight: .regular)
            emptyLabel.translatesAutoresizingMaskIntoConstraints = false
            
            skillsSection.addSubview(emptyLabel)
            NSLayoutConstraint.activate([
                emptyLabel.topAnchor.constraint(equalTo: skillsCollectionView.topAnchor),
                emptyLabel.leadingAnchor.constraint(equalTo: skillsCollectionView.leadingAnchor)
            ])
        }
        
        // Social Links default empty state
        let socialEmptyTag = 902
        if socialLinksSection.viewWithTag(socialEmptyTag) == nil {
            socialLinksTableView.isHidden = true
            if let hc = socialLinksTableView.constraints.first(where: { $0.firstAttribute == .height }) {
                hc.constant = 24
            }
            let emptyLabel = UILabel()
            emptyLabel.tag = socialEmptyTag
            emptyLabel.text = "No social links added"
            emptyLabel.textColor = UIColor(white: 0.5, alpha: 1.0)
            emptyLabel.font = UIFont.systemFont(ofSize: 15, weight: .regular)
            emptyLabel.translatesAutoresizingMaskIntoConstraints = false
            
            socialLinksSection.addSubview(emptyLabel)
            NSLayoutConstraint.activate([
                emptyLabel.topAnchor.constraint(equalTo: socialLinksTableView.topAnchor),
                emptyLabel.leadingAnchor.constraint(equalTo: socialLinksTableView.leadingAnchor)
            ])
        }
    }
    
    private func setupCollectionView() {
        skillsCollectionView.delegate = self
        skillsCollectionView.dataSource = self
        
        let layout = UICollectionViewFlowLayout()
        layout.scrollDirection = .horizontal
        layout.minimumInteritemSpacing = 8
        layout.minimumLineSpacing = 8
        layout.estimatedItemSize = UICollectionViewFlowLayout.automaticSize
        skillsCollectionView.collectionViewLayout = layout
        skillsCollectionView.backgroundColor = .clear
        skillsCollectionView.showsHorizontalScrollIndicator = false
    }
    
    private func setupTableView() {
        socialLinksTableView.delegate = self
        socialLinksTableView.dataSource = self
        // Cell already registered in storyboard
        socialLinksTableView.backgroundColor = .clear
        socialLinksTableView.isScrollEnabled = false
        socialLinksTableView.separatorStyle = .none
        socialLinksTableView.rowHeight = 50
    }
    
    private func styleStatsLabel(_ label: UILabel) {
        label.textColor = .white
        label.font = UIFont.systemFont(ofSize: 28, weight: .bold)
    }

    // MARK: - Guest / Auth State
    private func loadAppropriateState() {
        if SessionState.shared.isAuthenticated {
            // Hide guest UI and show full profile
            guestContainerView?.removeFromSuperview()
            guestContainerView = nil
            signInButton = nil

            scrollView.isHidden = false
            skillsSection.isHidden = false
            socialLinksSection.isHidden = false
            teamsSection.isHidden = false

            loadUserData()
        } else {
            // Show guest placeholder
            showGuestPlaceholder()
        }
    }

    private func showGuestPlaceholder() {
        scrollView.isHidden = true

        if guestContainerView == nil {
            let stack = UIStackView()
            stack.axis = .vertical
            stack.alignment = .center
            stack.spacing = 16
            stack.translatesAutoresizingMaskIntoConstraints = false

            let titleLabel = UILabel()
            titleLabel.text = "You’re browsing as a guest"
            titleLabel.textColor = .white
            titleLabel.font = UIFont.systemFont(ofSize: 22, weight: .semibold)

            let messageLabel = UILabel()
            messageLabel.text = "Sign in to see your profile, teams, and hackathon registrations."
            messageLabel.textColor = UIColor(white: 0.8, alpha: 1.0)
            messageLabel.font = UIFont.systemFont(ofSize: 15)
            messageLabel.numberOfLines = 0
            messageLabel.textAlignment = .center

            let button = UIButton(type: .system)
            button.setTitle("Sign in to continue", for: .normal)
            button.setTitleColor(.white, for: .normal)
            button.titleLabel?.font = UIFont.systemFont(ofSize: 17, weight: .semibold)
            button.backgroundColor = UIColor(red: 0.33, green: 0.38, blue: 0.96, alpha: 1.0)
            button.layer.cornerRadius = 12
            button.contentEdgeInsets = UIEdgeInsets(top: 12, left: 24, bottom: 12, right: 24)
            button.addTarget(self, action: #selector(signInButtonTapped), for: .touchUpInside)

            stack.addArrangedSubview(titleLabel)
            stack.addArrangedSubview(messageLabel)
            stack.addArrangedSubview(button)

            view.addSubview(stack)
            NSLayoutConstraint.activate([
                stack.centerXAnchor.constraint(equalTo: view.centerXAnchor),
                stack.centerYAnchor.constraint(equalTo: view.centerYAnchor),
                stack.leadingAnchor.constraint(greaterThanOrEqualTo: view.leadingAnchor, constant: 24),
                stack.trailingAnchor.constraint(lessThanOrEqualTo: view.trailingAnchor, constant: -24)
            ])

            guestContainerView = stack
            signInButton = button
        }
    }

    @objc private func signInButtonTapped() {
        AuthGate.requireAuth(from: self) { [weak self] in
            self?.loadAppropriateState()
        }
    }
    
    // MARK: - Data Loading
    private func loadUserData() {
        // Get current user
        currentUser = UserDataModel.shared.getCurrentUser()
        
        guard let user = currentUser else {
            print("⚠️ No current user found")
            return
        }
        
        // Update UI
        fullNameLabel.text = user.fullName
        usernameLabel.text = "@\(user.username)"
        
        // Bio
        if let bio = user.bio, !bio.isEmpty {
            bioLabel.text = bio
            bioLabel.isHidden = false
        } else {
            bioLabel.isHidden = true
        }
        
        // Stats — computed from real data
        let userTeams = TeamDataModel.shared.getTeamsForCurrentUser()
        let teamsCount = userTeams.count
        
        // Hackathons count = distinct hackathon IDs across all user's teams
        let hackathonsCount = Set(userTeams.compactMap { $0.hackathonId }).count
        
        // Projects count = teams that have an associated hackathon (i.e. a submission context)
        let projectsCount = userTeams.filter { $0.hackathonId != nil }.count
        
        hackathonsCountLabel.text = "\(hackathonsCount)"
        teamsCountLabel.text = "\(teamsCount)"
        projectsCountLabel.text = "\(projectsCount)"
        
        // Skills
        let skillsEmptyTag = 901
        skillsSection.viewWithTag(skillsEmptyTag)?.removeFromSuperview()
        
        if let skills = user.skills, !skills.isEmpty {
            userSkills = skills
            skillsSection.isHidden = false
            skillsCollectionView.isHidden = false
            if let hc = skillsCollectionView.constraints.first(where: { $0.firstAttribute == .height }) {
                hc.constant = 50
            }
            skillsCollectionView.reloadData()
        } else {
            userSkills = []
            skillsSection.isHidden = false
            skillsCollectionView.isHidden = true
            if let hc = skillsCollectionView.constraints.first(where: { $0.firstAttribute == .height }) {
                hc.constant = 8
            }
            
            let emptyLabel = UILabel()
            emptyLabel.tag = skillsEmptyTag
            emptyLabel.text = "No skills added"
            emptyLabel.textColor = UIColor(white: 0.5, alpha: 1.0)
            emptyLabel.font = UIFont.systemFont(ofSize: 15, weight: .regular)
            emptyLabel.translatesAutoresizingMaskIntoConstraints = false
            
            skillsSection.addSubview(emptyLabel)
            NSLayoutConstraint.activate([
                emptyLabel.topAnchor.constraint(equalTo: skillsCollectionView.topAnchor),
                emptyLabel.leadingAnchor.constraint(equalTo: skillsCollectionView.leadingAnchor)
            ])
            skillsCollectionView.reloadData()
        }
        
        // Social Links
        socialLinks = []
        
        if let github = user.github, !github.isEmpty {
            socialLinks.append((title: "GitHub", url: github))
        }
        if let linkedIn = user.linkedIn, !linkedIn.isEmpty {
            socialLinks.append((title: "LinkedIn", url: linkedIn))
        }
        if let twitter = user.twitter, !twitter.isEmpty {
            socialLinks.append((title: "Twitter", url: twitter))
        }
        if let website = user.website, !website.isEmpty {
            socialLinks.append((title: "Website", url: website))
        }
        
        let socialEmptyTag = 902
        socialLinksSection.viewWithTag(socialEmptyTag)?.removeFromSuperview()
        
        if socialLinks.isEmpty {
            socialLinksSection.isHidden = false
            socialLinksTableView.isHidden = true
            if let hc = socialLinksTableView.constraints.first(where: { $0.firstAttribute == .height }) {
                hc.constant = 24
            }
            
            let emptyLabel = UILabel()
            emptyLabel.tag = socialEmptyTag
            emptyLabel.text = "No social links added"
            emptyLabel.textColor = UIColor(white: 0.5, alpha: 1.0)
            emptyLabel.font = UIFont.systemFont(ofSize: 15, weight: .regular)
            emptyLabel.translatesAutoresizingMaskIntoConstraints = false
            
            socialLinksSection.addSubview(emptyLabel)
            NSLayoutConstraint.activate([
                emptyLabel.topAnchor.constraint(equalTo: socialLinksTableView.topAnchor),
                emptyLabel.leadingAnchor.constraint(equalTo: socialLinksTableView.leadingAnchor)
            ])
            socialLinksTableView.reloadData()
        } else {
            socialLinksSection.isHidden = false
            socialLinksTableView.isHidden = false
            
            // Update table view height constraint based on number of rows
            // Each row is 50pt (42pt cell + 8pt spacing)
            let tableHeight = CGFloat(socialLinks.count * 50)
            if let heightConstraint = socialLinksTableView.constraints.first(where: { $0.firstAttribute == .height }) {
                heightConstraint.constant = tableHeight
            }
            socialLinksTableView.reloadData()
        }
        
        // Teams section — show most recent real team, or hide the section (reuses userTeams from stats above)
        if let latestTeam = userTeams.first {
            teamsSection.isHidden = false
            
            // Show hackathon name if linked, otherwise show team name only
            if let hackathonId = latestTeam.hackathonId,
               let hackathon = HackathonDataModel.shared.getHackathon(by: hackathonId) {
                teamNameLabel.text = hackathon.name
            } else {
                teamNameLabel.text = latestTeam.name
            }
            teamSubtitleLabel.text = "Team: \(latestTeam.name)"
        } else {
            teamsSection.isHidden = true
        }
    }
    
}

// MARK: - UITableViewDelegate, UITableViewDataSource
extension ProfileViewController: UITableViewDelegate, UITableViewDataSource {
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return socialLinks.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: SocialLinkCell.reuseIdentifier, for: indexPath) as? SocialLinkCell else {
            return UITableViewCell()
        }
        
        let link = socialLinks[indexPath.row]
        cell.configure(with: link.title)
        
        return cell
    }
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return 50
    }
    
    func tableView(_ tableView: UITableView, heightForHeaderInSection section: Int) -> CGFloat {
        return 0
    }
    
    func tableView(_ tableView: UITableView, heightForFooterInSection section: Int) -> CGFloat {
        return 0
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let link = socialLinks[indexPath.row]
        guard let url = URL(string: link.url) else { return }
        UIApplication.shared.open(url)
    }
}

// MARK: - UICollectionViewDelegate, UICollectionViewDataSource
extension ProfileViewController: UICollectionViewDelegate, UICollectionViewDataSource {
    
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return userSkills.count
    }
    
    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        guard let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "SkillTagCell", for: indexPath) as? SkillTagCell else {
            return UICollectionViewCell()
        }
        
        let skill = userSkills[indexPath.item]
        cell.configure(with: skill, isSelected: true)  // Always selected (blue) for display
        
        return cell
    }
}

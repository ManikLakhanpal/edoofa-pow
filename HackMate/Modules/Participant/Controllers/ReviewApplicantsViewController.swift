//
//  ReviewApplicantsViewController.swift
//  HackMate
//
//  Created by Aniket Singla on 18/12/25.
//

import UIKit

protocol ApplicantCellDelegate: AnyObject {
    func didTapAccept(for request: TeamJoinRequest, user: User)
    func didTapReject(for request: TeamJoinRequest, user: User)
}

class ReviewApplicantsViewController: UIViewController {
    
    // MARK: - IBOutlets
    @IBOutlet weak var subtitleLabel: UILabel!
    @IBOutlet weak var tableView: UITableView!
    
    // MARK: - Properties
    var team: Team?
    private var pendingRequests: [TeamJoinRequest] = []
    private var requestUsers: [UUID: User] = [:]
    
    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupTableView()
        loadPendingRequests()
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        // Refresh requests when view appears
        loadPendingRequests()
    }
    
    // MARK: - Setup
    private func setupUI() {
        // Background color #101114
        view.backgroundColor = UIColor(red: 0.063, green: 0.067, blue: 0.114, alpha: 1.0)
        
        // Navigation bar styling
        navigationController?.navigationBar.prefersLargeTitles = false
        navigationItem.title = "Review Applicants"
        
        let appearance = UINavigationBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = UIColor(red: 0.063, green: 0.067, blue: 0.114, alpha: 1.0)
        appearance.titleTextAttributes = [.foregroundColor: UIColor.white]
        
        navigationController?.navigationBar.standardAppearance = appearance
        navigationController?.navigationBar.scrollEdgeAppearance = appearance
        navigationController?.navigationBar.tintColor = .white
        
        // Subtitle label styling
        subtitleLabel.textColor = UIColor(red: 0.6, green: 0.6, blue: 0.6, alpha: 1.0)
        updateSubtitle()
    }
    
    private func setupTableView() {
        tableView.delegate = self
        tableView.dataSource = self
        tableView.backgroundColor = .clear
        tableView.separatorStyle = .none
        tableView.rowHeight = 120
        tableView.estimatedRowHeight = 120
    }
    
    private func updateSubtitle() {
        let count = pendingRequests.count
        subtitleLabel.text = count == 1 ? "1 pending request" : "\(count) pending requests"
    }
    
    // MARK: - Data Loading
    private func loadPendingRequests() {
        guard let team = team else { return }
        
        // Fetch all pending requests for this team
        let allRequests = TeamJoinRequestDataModel.shared.getRequests(forTeam: team.id)
        pendingRequests = allRequests.filter { $0.status == .pending }
        
        // Load user data for each request
        requestUsers.removeAll()
        let allUsers = UserDataModel.shared.getAllUsers()
        
        for request in pendingRequests {
            if let user = allUsers.first(where: { $0.id == request.userId }) {
                requestUsers[request.userId] = user
            }
        }
        
        updateSubtitle()
        tableView.reloadData()
    }
    
    // MARK: - Accept/Reject Logic
    private func acceptRequest(_ request: TeamJoinRequest, user: User) {
        guard var team = team else { return }
        
        // Show loading indicator or disable buttons
        showLoadingAlert()
        
        // 1. Accept the join request
        _ = TeamJoinRequestDataModel.shared.acceptRequest(id: request.id)
        
        // 2. Add user to team as member
        _ = TeamMemberDataModel.shared.createTeamMember(
            teamId: team.id,
            userId: user.id,
            role: .member
        )
        
        // 3. Update team's memberIds array
        if !team.memberIds.contains(user.id) {
            team.memberIds.append(user.id)
            TeamDataModel.shared.updateTeam(team)
        }
        
        // 4. Send notification to user
        _ = NotificationDataModel.shared.createNotification(
            username: user.username,
            title: "Request Accepted",
            message: "Your request to join \(team.name) has been accepted!",
            type: .team,
            actionTitle: "View Team",
            relatedId: team.id
        )
        
        // 5. Remove from pending list and reload
        if let index = pendingRequests.firstIndex(where: { $0.id == request.id }) {
            pendingRequests.remove(at: index)
            requestUsers.removeValue(forKey: user.id)
        }
        
        dismissLoadingAlert()
        
        // 6. Show success message
        showToast(message: "\(user.fullName) has been added to the team")
        
        // 7. Refresh UI
        updateSubtitle()
        tableView.reloadData()
        
        // If no more requests, pop back
        if pendingRequests.isEmpty {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
                self?.navigationController?.popViewController(animated: true)
            }
        }
    }
    
    private func rejectRequest(_ request: TeamJoinRequest, user: User) {
        guard let team = team else { return }
        
        // Show confirmation alert
        let alert = UIAlertController(
            title: "Reject Request",
            message: "Are you sure you want to reject \(user.fullName)'s request to join?",
            preferredStyle: .alert
        )
        
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        
        alert.addAction(UIAlertAction(title: "Reject", style: .destructive) { [weak self] _ in
            // 1. Reject the join request
            _ = TeamJoinRequestDataModel.shared.rejectRequest(id: request.id)
            
            // 2. Send notification to user
            _ = NotificationDataModel.shared.createNotification(
                username: user.username,
                title: "Request Declined",
                message: "Your request to join \(team.name) was declined",
                type: .team,
                relatedId: team.id
            )
            
            // 3. Remove from pending list and reload
            if let index = self?.pendingRequests.firstIndex(where: { $0.id == request.id }) {
                self?.pendingRequests.remove(at: index)
                self?.requestUsers.removeValue(forKey: user.id)
            }
            
            // 4. Show success message
            self?.showToast(message: "Request rejected")
            
            // 5. Refresh UI
            self?.updateSubtitle()
            self?.tableView.reloadData()
            
            // If no more requests, pop back
            if self?.pendingRequests.isEmpty == true {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    self?.navigationController?.popViewController(animated: true)
                }
            }
        })
        
        present(alert, animated: true)
    }
    
    // MARK: - Helper Methods
    private func showLoadingAlert() {
        let alert = UIAlertController(title: nil, message: "Processing...", preferredStyle: .alert)
        let loadingIndicator = UIActivityIndicatorView(frame: CGRect(x: 10, y: 5, width: 50, height: 50))
        loadingIndicator.hidesWhenStopped = true
        loadingIndicator.style = .medium
        loadingIndicator.startAnimating()
        alert.view.addSubview(loadingIndicator)
        present(alert, animated: true, completion: nil)
    }
    
    private func dismissLoadingAlert() {
        dismiss(animated: true, completion: nil)
    }
    
    private func showToast(message: String) {
        let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        present(alert, animated: true)
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
            self?.dismiss(animated: true, completion: nil)
        }
    }
}

// MARK: - UITableViewDataSource
extension ReviewApplicantsViewController: UITableViewDataSource {
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return pendingRequests.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: "ApplicantCell", for: indexPath) as? ApplicantCell else {
            return UITableViewCell()
        }
        
        let request = pendingRequests[indexPath.row]
        if let user = requestUsers[request.userId] {
            cell.configure(with: user, request: request)
            cell.delegate = self
        }
        
        return cell
    }
}

// MARK: - UITableViewDelegate
extension ReviewApplicantsViewController: UITableViewDelegate {
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
    }
}

// MARK: - ApplicantCellDelegate
extension ReviewApplicantsViewController: ApplicantCellDelegate {
    
    func didTapAccept(for request: TeamJoinRequest, user: User) {
        acceptRequest(request, user: user)
    }
    
    func didTapReject(for request: TeamJoinRequest, user: User) {
        rejectRequest(request, user: user)
    }
}

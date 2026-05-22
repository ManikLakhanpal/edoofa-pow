//
//  ViewJoinRequestViewController.swift
//  HackMate
//
//  Created by Aniket Singla on 24/11/25.
//

import UIKit

class ViewJoinRequestViewController: UIViewController {
    
    // MARK: - Outlets
    @IBOutlet weak var tableView: UITableView!
    @IBOutlet weak var emptyStateLabel: UILabel!
    
    // MARK: - Properties
    var teamId: UUID?
    private var pendingRequests: [TeamJoinRequest] = []
    
    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupTableView()
        loadRequests()
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        loadRequests()
    }
    
    // MARK: - Setup
    private func setupUI() {
        view.backgroundColor = UIColor(red: 0.063, green: 0.067, blue: 0.114, alpha: 1.0)
        title = "Review Applicants"
    }
    
    private func setupTableView() {
        tableView.delegate = self
        tableView.dataSource = self
        tableView.backgroundColor = .clear
        tableView.separatorStyle = .none
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 140
    }
    
    // MARK: - Data Loading
    private func loadRequests() {
        guard let teamId = teamId else {
            pendingRequests = []
            updateEmptyState()
            return
        }
        
        pendingRequests = TeamJoinRequestDataModel.shared.getPendingRequests(forTeam: teamId)
        updateEmptyState()
        tableView.reloadData()
    }
    
    private func updateEmptyState() {
        emptyStateLabel.isHidden = !pendingRequests.isEmpty
    }
    
    // MARK: - Actions
    private func handleAccept(request: TeamJoinRequest) {
        // Create team member
        let teamMember = TeamMemberDataModel.shared.createTeamMember(
            teamId: request.teamId,
            userId: request.userId,
            role: .member
        )
        
        // Update request status to accepted
        _ = TeamJoinRequestDataModel.shared.acceptRequest(id: request.id)
        
        // Remove from pending list
        if let index = pendingRequests.firstIndex(where: { $0.id == request.id }) {
            pendingRequests.remove(at: index)
        }
        
        // Reload table
        tableView.reloadData()
        updateEmptyState()
        
        // Show confirmation
        showAlert(title: "Request Accepted", message: "The user has been added to your team.")
    }
    
    private func handleReject(request: TeamJoinRequest) {
        // Update request status to rejected
        _ = TeamJoinRequestDataModel.shared.rejectRequest(id: request.id)
        
        // Remove from pending list
        if let index = pendingRequests.firstIndex(where: { $0.id == request.id }) {
            pendingRequests.remove(at: index)
        }
        
        // Reload table
        tableView.reloadData()
        updateEmptyState()
        
        // Show confirmation
        showAlert(title: "Request Rejected", message: "The join request has been rejected.")
    }
    
    private func showAlert(title: String, message: String) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
}

// MARK: - UITableViewDataSource
extension ViewJoinRequestViewController: UITableViewDataSource {
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return pendingRequests.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(
            withIdentifier: "ViewJoinRequestCell",
            for: indexPath
        ) as? ViewJoinRequestTableViewCell else {
            return UITableViewCell()
        }
        
        let request = pendingRequests[indexPath.row]
        cell.configure(with: request)
        
        // Set button action closures
        cell.onAccept = { [weak self] in
            self?.handleAccept(request: request)
        }
        
        cell.onReject = { [weak self] in
            self?.handleReject(request: request)
        }
        
        return cell
    }
}

// MARK: - UITableViewDelegate
extension ViewJoinRequestViewController: UITableViewDelegate {
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
    }
}

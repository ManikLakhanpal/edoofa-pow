//
//  NotificationViewController.swift
//  HackMate
//
//  Created by Aniket Singla on 21/11/25.
//

import UIKit

class NotificationViewController: UIViewController {
    
    // MARK: - Outlets
    @IBOutlet weak var tableView: UITableView!
    @IBOutlet weak var allButton: UIButton!
    @IBOutlet weak var unreadButton: UIButton!
    
    // MARK: - Properties
    private var notifications: [AppNotification] = []
    private var filteredNotifications: [AppNotification] = []
    private var showUnreadOnly = false
    private var currentUsername: String {
        return UserDataModel.shared.getCurrentUser()?.username ?? "Guest"
    }
    
    // Sliding indicator for glass morphism effect
    private var slidingIndicator: UIView!
    private var indicatorLeadingConstraint: NSLayoutConstraint!
    private var filterContainerView: UIView!
    
    // MARK: - Colors
    private let selectedColor = UIColor(red: 0.071, green: 0.071, blue: 0.129, alpha: 1.0) // #121221
    private let unselectedColor = UIColor(red: 0.141, green: 0.161, blue: 0.278, alpha: 1.0) // #242947
    private let backgroundColor = UIColor(red: 0.102, green: 0.106, blue: 0.180, alpha: 1.0) // Darker background for container
    
    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        loadNotifications()
        setupUI()
        setupTableView()
    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        
        // Setup sliding indicator after layout is complete
        if slidingIndicator == nil {
            setupSlidingIndicator()
        }
    }
    
    // MARK: - Setup
    private func setupUI() {
        // Background color
        view.backgroundColor = UIColor(red: 0.071, green: 0.071, blue: 0.129, alpha: 1.0) // #121221
        
        // Navigation bar
        navigationController?.navigationBar.tintColor = .white
        navigationController?.navigationBar.titleTextAttributes = [.foregroundColor: UIColor.white]
        navigationController?.navigationBar.largeTitleTextAttributes = [.foregroundColor: UIColor.white]
        
        // Find filter container programmatically
        filterContainerView = allButton.superview?.superview
        
        // Filter container styling
        filterContainerView?.backgroundColor = backgroundColor
        filterContainerView?.layer.cornerRadius = 12
        
        // Make buttons transparent (indicator will provide background)
        allButton.backgroundColor = .clear
        unreadButton.backgroundColor = .clear
        allButton.setTitleColor(.white, for: .normal)
        unreadButton.setTitleColor(.white, for: .normal)
    }
    
    private func setupSlidingIndicator() {
        guard let containerView = filterContainerView else { return }
        
        // Create sliding indicator view
        slidingIndicator = UIView()
        slidingIndicator.backgroundColor = selectedColor
        slidingIndicator.layer.cornerRadius = 12
        slidingIndicator.translatesAutoresizingMaskIntoConstraints = false
        
        // Glass morphism effect
        slidingIndicator.layer.borderWidth = 1.5
        slidingIndicator.layer.borderColor = UIColor(white: 1.0, alpha: 0.15).cgColor
        
        // Subtle shadow
        slidingIndicator.layer.shadowColor = UIColor.black.cgColor
        slidingIndicator.layer.shadowOffset = CGSize(width: 0, height: 2)
        slidingIndicator.layer.shadowOpacity = 0.3
        slidingIndicator.layer.shadowRadius = 4
        
        // Insert indicator behind buttons
        containerView.insertSubview(slidingIndicator, at: 0)
        
        // Setup constraints
        indicatorLeadingConstraint = slidingIndicator.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 0)
        
        NSLayoutConstraint.activate([
            slidingIndicator.topAnchor.constraint(equalTo: containerView.topAnchor, constant: 0),
            slidingIndicator.bottomAnchor.constraint(equalTo: containerView.bottomAnchor, constant: 0),
            slidingIndicator.widthAnchor.constraint(equalTo: allButton.widthAnchor),
            indicatorLeadingConstraint
        ])
        
        // Initial position (All button selected)
        view.layoutIfNeeded()
    }
    
    private func setupTableView() {
        tableView.delegate = self
        tableView.dataSource = self
        tableView.backgroundColor = .clear
        tableView.separatorStyle = .none
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 100
        tableView.showsVerticalScrollIndicator = true
    }
    
    // MARK: - Data Loading
    private func loadNotifications() {
        // Get notifications for the current user
        notifications = NotificationDataModel.shared.getNotifications(forUser: currentUsername)

        // Apply filter
        applyFilter()
    }
    
    private func applyFilter() {
        if showUnreadOnly {
            filteredNotifications = notifications.filter { !$0.isRead }
        } else {
            filteredNotifications = notifications
        }

        DispatchQueue.main.async {
            self.updateEmptyState()
            self.tableView.reloadData()
        }
    }

    private func updateEmptyState() {
        if filteredNotifications.isEmpty {
            let label = UILabel()
            label.text = "No notifications yet"
            label.textColor = UIColor(white: 0.7, alpha: 1.0)
            label.textAlignment = .center
            label.numberOfLines = 0
            label.font = .systemFont(ofSize: 16, weight: .medium)
            tableView.backgroundView = label
        } else {
            tableView.backgroundView = nil
        }
    }
    
    private func animateSlidingIndicator(toButton button: UIButton) {
        guard indicatorLeadingConstraint != nil else { return }
        
        let targetLeading: CGFloat
        if button == allButton {
            targetLeading = 0
        } else {
            targetLeading = allButton.frame.width + 12 // Width of first button + spacing
        }
        
        indicatorLeadingConstraint.constant = targetLeading
        
        UIView.animate(withDuration: 0.3, delay: 0, options: .curveEaseInOut, animations: {
            self.view.layoutIfNeeded()
        })
    }
    
    // MARK: - Actions
    @IBAction func allButtonTapped(_ sender: UIButton) {
        guard showUnreadOnly else { return } // Already showing all
        showUnreadOnly = false
        animateSlidingIndicator(toButton: allButton)
        applyFilter()
    }
    
    @IBAction func unreadButtonTapped(_ sender: UIButton) {
        guard !showUnreadOnly else { return } // Already showing unread
        showUnreadOnly = true
        animateSlidingIndicator(toButton: unreadButton)
        applyFilter()
    }
    
    @IBAction func markAllAsReadTapped(_ sender: UIBarButtonItem) {
        // Mark all notifications as read
        for i in notifications.indices {
            if notifications[i].username == currentUsername {
                notifications[i].isRead = true
            }
        }
        
        // Update data model
        NotificationDataModel.shared.markAllAsRead(forUser: currentUsername)
        
        // Reload data
        applyFilter()
    }
}

// MARK: - UITableViewDelegate, UITableViewDataSource
extension NotificationViewController: UITableViewDelegate, UITableViewDataSource {
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        if filteredNotifications.isEmpty {
            // Show empty state
            tableView.backgroundView = createEmptyStateView()
        } else {
            tableView.backgroundView = nil
        }
        return filteredNotifications.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let notification = filteredNotifications[indexPath.row]
        
        switch notification.type {
        case .team:
            guard let cell = tableView.dequeueReusableCell(withIdentifier: "TeamNotificationCell", for: indexPath) as? TeamNotificationCell else {
                return UITableViewCell()
            }
            cell.configure(with: notification)
            return cell
            
        case .results:
            guard let cell = tableView.dequeueReusableCell(withIdentifier: "ResultsNotificationCell", for: indexPath) as? ResultsNotificationCell else {
                return UITableViewCell()
            }
            cell.configure(with: notification)
            return cell
            
        case .hackathon:
            guard let cell = tableView.dequeueReusableCell(withIdentifier: "HackathonNotificationCell", for: indexPath) as? HackathonNotificationCell else {
                return UITableViewCell()
            }
            cell.configure(with: notification)
            return cell
            
        case .system:
            guard let cell = tableView.dequeueReusableCell(withIdentifier: "SystemNotificationCell", for: indexPath) as? SystemNotificationCell else {
                return UITableViewCell()
            }
            cell.configure(with: notification)
            return cell
        }
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        var notification = filteredNotifications[indexPath.row]
        
        // Mark as read if unread
        if !notification.isRead {
            notification.isRead = true
            
            // Update in main array
            if let mainIndex = notifications.firstIndex(where: { $0.id == notification.id }) {
                notifications[mainIndex].isRead = true
            }
            
            // Update filtered array
            filteredNotifications[indexPath.row].isRead = true
            
            // Update data model
            NotificationDataModel.shared.markAsRead(id: notification.id)
            
            // Reload cell to update appearance
            tableView.reloadRows(at: [indexPath], with: .automatic)
        }
        
        // Handle team notifications based on type
        if notification.type == .team {
            handleTeamNotification(notification: notification)
        }
    }
    
    private func handleTeamNotification(notification: AppNotification) {
        // Handle team invitation (user receiving invitation)
        if notification.title.contains("Team Invitation") {
            handleTeamInvitation(notification: notification)
            return
        }
        
        // Handle invitation declined (leader receiving decline notice)
        if notification.title.contains("Invitation Declined") {
            showDeclinedAlert(notification: notification)
            return
        }
        
        // Handle invitation accepted (leader receiving acceptance notice)
        if notification.title.contains("Invitation Accepted") {
            navigateToTeam(notification: notification)
            return
        }
        
        // Default: navigate to team if relatedId exists
        if notification.relatedId != nil {
            navigateToTeam(notification: notification)
        }
    }
    
    private func showDeclinedAlert(notification: AppNotification) {
        let alert = UIAlertController(
            title: notification.title,
            message: notification.message,
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
    
    private func navigateToTeam(notification: AppNotification) {
        guard let teamId = notification.relatedId else {
            showError(message: "Team information not found.")
            return
        }
        
        guard let team = TeamDataModel.shared.getTeam(by: teamId) else {
            showError(message: "Team not found.")
            return
        }
        
        // Navigate to team details
        let storyboard = UIStoryboard(name: "Teams", bundle: nil)
        if let teamVC = storyboard.instantiateViewController(withIdentifier: "ViewTeamInTeamsViewController") as? ViewTeamInTeamsViewController {
            teamVC.team = team
            navigationController?.pushViewController(teamVC, animated: true)
        }
    }
    
    private func handleTeamInvitation(notification: AppNotification) {
        guard let teamId = notification.relatedId else {
            showError(message: "Team information not found.")
            return
        }
        
        // Get the team
        guard let team = TeamDataModel.shared.getTeam(by: teamId) else {
            showError(message: "Team not found.")
            return
        }
        
        // Get the current user
        guard let currentUser = UserDataModel.shared.getCurrentUser() else {
            showError(message: "User not found.")
            return
        }
        
        // Find the join request
        let joinRequests = TeamJoinRequestDataModel.shared.getPendingRequests(forTeam: teamId)
        guard let joinRequest = joinRequests.first(where: { $0.userId == currentUser.id }) else {
            showError(message: "Invitation not found or has already been responded to.")
            return
        }
        
        // Get hackathon
        let hackathon = team.hackathonId != nil ? HackathonDataModel.shared.getHackathon(by: team.hackathonId!) : nil
        
        // Present team invitation response modal
        let storyboard = UIStoryboard(name: "Teams", bundle: nil)
        guard let responseVC = storyboard.instantiateViewController(withIdentifier: "TeamInvitationResponseViewController") as? TeamInvitationResponseViewController else {
            showError(message: "Failed to load invitation screen.")
            return
        }
        responseVC.team = team
        responseVC.hackathon = hackathon
        responseVC.notification = notification
        responseVC.joinRequest = joinRequest
        responseVC.modalPresentationStyle = .fullScreen
        
        // Refresh notifications when response is given
        responseVC.onResponse = { [weak self] in
            self?.loadNotifications()
        }
        
        present(responseVC, animated: true)
    }
    
    private func showError(message: String) {
        let alert = UIAlertController(title: "Error", message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
    
    private func createEmptyStateView() -> UIView {
        let emptyView = UIView(frame: tableView.bounds)
        
        let messageLabel = UILabel()
        messageLabel.text = showUnreadOnly ? "No unread notifications" : "No notifications"
        messageLabel.textColor = UIColor(red: 0.459, green: 0.482, blue: 0.643, alpha: 1.0)
        messageLabel.font = UIFont.systemFont(ofSize: 17)
        messageLabel.textAlignment = .center
        messageLabel.translatesAutoresizingMaskIntoConstraints = false
        
        emptyView.addSubview(messageLabel)
        
        NSLayoutConstraint.activate([
            messageLabel.centerXAnchor.constraint(equalTo: emptyView.centerXAnchor),
            messageLabel.centerYAnchor.constraint(equalTo: emptyView.centerYAnchor)
        ])
        
        return emptyView
    }
}

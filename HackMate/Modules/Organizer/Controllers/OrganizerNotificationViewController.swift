//
//  OrganizerNotificationViewController.swift
//  HackMate
//
//  Created by Aniket Singla on 24/11/25.
//

import UIKit

class OrganizerNotificationViewController: UIViewController {
    
    // MARK: - Outlets
    @IBOutlet weak var tableView: UITableView!
    @IBOutlet weak var allButton: UIButton!
    @IBOutlet weak var unreadButton: UIButton!
    @IBOutlet weak var filterContainer: UIView!
    
    // MARK: - Properties
    private var notifications: [AppNotification] = []
    private var filteredNotifications: [AppNotification] = []
    private var showUnreadOnly = false
    private var organizerUsername: String {
        // Use OrganizationDataModel — organizers are NOT participants
        return OrganizationDataModel.shared.getCurrentOrganization()?.organizationName ?? "HackMateOrganizer"
    }
    
    // Sliding indicator for glass morphism effect
    private var slidingIndicator: UIView!
    private var indicatorLeadingConstraint: NSLayoutConstraint!
    
    // MARK: - Colors
    private let selectedColor = UIColor(red: 0.071, green: 0.071, blue: 0.129, alpha: 1.0) // #121221
    private let unselectedColor = UIColor(red: 0.141, green: 0.161, blue: 0.278, alpha: 1.0) // #242947
    private let backgroundColor = UIColor(red: 0.102, green: 0.106, blue: 0.180, alpha: 1.0) // Filter container

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupTableView()
        loadNotifications()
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
        // Navigation bar
        navigationController?.navigationBar.tintColor = .white
        navigationController?.navigationBar.titleTextAttributes = [.foregroundColor: UIColor.white]
        
        navigationController?.navigationBar.prefersLargeTitles = true
        navigationController?.navigationBar.largeTitleTextAttributes = [.foregroundColor: UIColor.white]
        navigationController?.navigationBar.tintColor = .white
        
        // Add "Mark all as read" button
        let markAllButton = UIBarButtonItem(title: "Mark all read", style: .plain, target: self, action: #selector(markAllAsReadTapped))
        navigationItem.rightBarButtonItem = markAllButton
        
        // Make buttons transparent (indicator will provide background)
        allButton.backgroundColor = .clear
        unreadButton.backgroundColor = .clear
    }
    
    private func setupSlidingIndicator() {
        guard let containerView = filterContainer else { return }
        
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
        tableView.estimatedRowHeight = 130
        tableView.showsVerticalScrollIndicator = true
    }
    
    // MARK: - Data Loading
    private func loadNotifications() {
        // Get notifications for the organizer user
        notifications = NotificationDataModel.shared.getNotifications(forUser: organizerUsername)

        // Apply filter
        applyFilter()
    }
    
    private func createDate(from string: String) -> Date {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d, h:mm a"
        formatter.timeZone = TimeZone.current
        return formatter.date(from: string) ?? Date()
    }
    
    private func applyFilter() {
        if showUnreadOnly {
            filteredNotifications = notifications.filter { !$0.isRead }
        } else {
            filteredNotifications = notifications
        }
        
        DispatchQueue.main.async {
            self.tableView.reloadData()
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
    
    @objc private func markAllAsReadTapped() {
        // Mark all notifications as read
        NotificationDataModel.shared.markAllAsRead(forUser: organizerUsername)
        
        // Reload data
        loadNotifications()
    }
}

// MARK: - UITableViewDelegate, UITableViewDataSource
extension OrganizerNotificationViewController: UITableViewDelegate, UITableViewDataSource {
    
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
        guard let cell = tableView.dequeueReusableCell(withIdentifier: "OrganizerNotificationCell", for: indexPath) as? OrganizerNotificationTableViewCell else {
            return UITableViewCell()
        }
        
        let notification = filteredNotifications[indexPath.row]
        cell.configure(with: notification)
        return cell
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

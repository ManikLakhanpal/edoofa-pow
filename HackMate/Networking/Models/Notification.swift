//
//  Notification.swift
//  HackMate
//
//  Created by Aniket Singla on 09/11/25.
//

import Foundation

// MARK: - Notification Model
struct AppNotification: Codable, Identifiable, Equatable {
    let id: UUID
    var username: String
    var title: String
    var message: String
    var type: NotificationType
    var isRead: Bool
    var createdAt: Date
    var actionTitle: String?     // e.g., "View Team"
    var relatedId: UUID?         // e.g., teamId or hackathonId

    enum NotificationType: String, Codable {
        case team = "Team"
        case hackathon = "Hackathon"
        case results = "Results"
        case system = "System"
    }

    // MARK: - Initializer
    init(
        username: String,
        title: String,
        message: String,
        type: NotificationType,
        isRead: Bool = false,
        actionTitle: String? = nil,
        relatedId: UUID? = nil
    ) {
        self.id = UUID()
        self.username = username
        self.title = title
        self.message = message
        self.type = type
        self.isRead = isRead
        self.createdAt = Date()
        self.actionTitle = actionTitle
        self.relatedId = relatedId
    }

    /// Init for loading from Supabase (preserves id)
    init(id: UUID, username: String, title: String, message: String, type: NotificationType, isRead: Bool = false, actionTitle: String? = nil, relatedId: UUID? = nil, createdAt: Date = Date()) {
        self.id = id
        self.username = username
        self.title = title
        self.message = message
        self.type = type
        self.isRead = isRead
        self.actionTitle = actionTitle
        self.relatedId = relatedId
        self.createdAt = createdAt
    }

    // MARK: - Time Ago Display
    func timeAgo() -> String {
        let interval = Date().timeIntervalSince(createdAt)
        let minutes = Int(interval / 60)
        let hours = Int(interval / 3600)

        if minutes < 1 { return "Just now" }
        else if minutes < 60 { return "\(minutes)m ago" }
        else if hours < 24 { return "\(hours)h ago" }
        else {
            let formatter = DateFormatter()
            formatter.dateFormat = "MMM d"
            return formatter.string(from: createdAt)
        }
    }

    static func == (lhs: AppNotification, rhs: AppNotification) -> Bool {
        return lhs.id == rhs.id
    }
}


// MARK: - Notification Data Model
class NotificationDataModel {

    static let shared = NotificationDataModel()

    private let documentsDirectory =
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!

    private let archiveURL: URL

    private var notifications: [AppNotification] = []

    private init() {
        archiveURL = documentsDirectory
            .appendingPathComponent("notifications")
            .appendingPathExtension("json")
        loadNotifications()
    }

    // MARK: - Public Methods

    func getAllNotifications() -> [AppNotification] {
        return notifications
    }

    func getNotification(by id: UUID) -> AppNotification? {
        return notifications.first(where: { $0.id == id })
    }

    func getNotifications(forUser username: String) -> [AppNotification] {
        return notifications.filter { $0.username == username }
    }

    func getUnreadNotifications(forUser username: String) -> [AppNotification] {
        return notifications.filter { $0.username == username && !$0.isRead }
    }

    // MARK: - CREATE

    func addNotification(_ notification: AppNotification) {
        notifications.insert(notification, at: 0)
        saveNotifications()
    }

    func createNotification(
        username: String,
        title: String,
        message: String,
        type: AppNotification.NotificationType,
        actionTitle: String? = nil,
        relatedId: UUID? = nil
    ) -> AppNotification {
        let newNotification = AppNotification(
            username: username,
            title: title,
            message: message,
            type: type,
            actionTitle: actionTitle,
            relatedId: relatedId
        )
        notifications.insert(newNotification, at: 0)
        saveNotifications()
        return newNotification
    }

    // MARK: - UPDATE

    func updateNotification(_ notification: AppNotification) {
        if let index = notifications.firstIndex(where: { $0.id == notification.id }) {
            notifications[index] = notification
            saveNotifications()
        }
    }

    func markAsRead(id: UUID) -> Bool {
        guard let index = notifications.firstIndex(where: { $0.id == id }) else {
            return false
        }
        notifications[index].isRead = true
        saveNotifications()
        return true
    }

    func markAllAsRead(forUser username: String) {
        for i in notifications.indices {
            if notifications[i].username == username {
                notifications[i].isRead = true
            }
        }
        saveNotifications()
    }

    // MARK: - DELETE

    func deleteNotification(by id: UUID) -> Bool {
        guard let index = notifications.firstIndex(where: { $0.id == id }) else {
            return false
        }
        notifications.remove(at: index)
        saveNotifications()
        return true
    }

    func deleteNotifications(forUser username: String) {
        notifications.removeAll { $0.username == username }
        saveNotifications()
    }

    // MARK: - UTILITIES

    func clearAll() {
        notifications.removeAll()
        saveNotifications()
    }

    // MARK: - Persistence

    private func loadNotifications() {
        if let saved = loadNotificationsFromDisk(), !saved.isEmpty {
            notifications = saved
        } else {
            notifications = []
        }
    }

    private func loadNotificationsFromDisk() -> [AppNotification]? {
        guard let codedData = try? Data(contentsOf: archiveURL) else { return nil }
        let decoder = JSONDecoder()
        return try? decoder.decode([AppNotification].self, from: codedData)
    }

    private func saveNotifications() {
        let encoder = JSONEncoder()
        guard let codedData = try? encoder.encode(notifications) else { return }
        try? codedData.write(to: archiveURL, options: .noFileProtection)
    }

    private func loadSampleNotifications() -> [AppNotification] {
        guard let url = Bundle.main.url(forResource: "sampleNotifications", withExtension: "json") else {
            return []
        }
        do {
            let jsonData = try Data(contentsOf: url)
            let decoder = JSONDecoder()
            return try decoder.decode([AppNotification].self, from: jsonData)
        } catch {
            print("Error loading sample notifications: \(error)")
            return []
        }
    }
}

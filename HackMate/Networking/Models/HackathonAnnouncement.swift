//
//  HackathonAnnouncement.swift
//  HackMate
//
//  Created by Manik Lakhanpal on 16/12/25.
//

import Foundation

// MARK: - Hackathon Announcement Model
struct HackathonAnnouncement: Codable, Identifiable, Equatable {
    let id: UUID
    let hackathonId: UUID
    var authorName: String
    var title: String
    var message: String
    var createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id, hackathonId, authorName, title, message, createdAt
    }

    init(id: UUID, hackathonId: UUID, authorName: String, title: String = "", message: String, createdAt: Date) {
        self.id = id
        self.hackathonId = hackathonId
        self.authorName = authorName
        self.title = title
        self.message = message
        self.createdAt = createdAt
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        hackathonId = try c.decode(UUID.self, forKey: .hackathonId)
        authorName = try c.decode(String.self, forKey: .authorName)
        title = (try? c.decode(String.self, forKey: .title)) ?? ""
        message = try c.decode(String.self, forKey: .message)
        createdAt = try c.decode(Date.self, forKey: .createdAt)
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
}



//
//  HackathonAnnouncementDataModel.swift
//  HackMate
//
//  Created by Aniket Singla on 16/12/25.
//

import Foundation

// MARK: - Hackathon Announcement Data Model
final class HackathonAnnouncementDataModel {

    static let shared = HackathonAnnouncementDataModel()

    private let documentsDirectory =
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!

    private let archiveURL: URL

    private var announcements: [HackathonAnnouncement] = []

    private init() {
        archiveURL = documentsDirectory
            .appendingPathComponent("hackathon_announcements")
            .appendingPathExtension("json")
        loadAnnouncements()
    }

    // MARK: - Public
    func getAllAnnouncements() -> [HackathonAnnouncement] {
        announcements
            .sorted(by: { $0.createdAt > $1.createdAt })
    }

    func getAnnouncements(forHackathon hackathonId: UUID) -> [HackathonAnnouncement] {
        announcements
            .filter { $0.hackathonId == hackathonId }
            .sorted(by: { $0.createdAt > $1.createdAt })
    }

    func addAnnouncement(_ announcement: HackathonAnnouncement) {
        announcements.append(announcement)
        saveAnnouncements()
    }

    // MARK: - Persistence
    private func loadAnnouncements() {
        if let saved = loadAnnouncementsFromDisk(), !saved.isEmpty {
            announcements = saved
        } else {
            announcements = loadSampleAnnouncements()
        }
    }

    private func loadAnnouncementsFromDisk() -> [HackathonAnnouncement]? {
        guard let codedData = try? Data(contentsOf: archiveURL) else { return nil }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .secondsSince1970
        return try? decoder.decode([HackathonAnnouncement].self, from: codedData)
    }

    private func saveAnnouncements() {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .secondsSince1970
        guard let codedData = try? encoder.encode(announcements) else { return }
        try? codedData.write(to: archiveURL, options: .noFileProtection)
    }

    private func loadSampleAnnouncements() -> [HackathonAnnouncement] {
        guard let url = Bundle.main.url(forResource: "sampleAnnouncements", withExtension: "json") else {
            return []
        }
        do {
            let jsonData = try Data(contentsOf: url)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .secondsSince1970
            return try decoder.decode([HackathonAnnouncement].self, from: jsonData)
        } catch {
            print("Error loading sample announcements: \(error)")
            return []
        }
    }
}



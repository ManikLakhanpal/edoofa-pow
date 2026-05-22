//
//  HackathonDraftManager.swift
//  HackMate
//
//  Created by Aniket Singla on 24/11/25.
//

import UIKit

/// Singleton manager to store hackathon creation data across Steps 1-4
class HackathonDraftManager {
    
    static let shared = HackathonDraftManager()
    
    // MARK: - Step 1 Properties (Basic Info)
    var bannerImage: UIImage?
    var name: String = ""
    var tagline: String = ""
    var description: String = ""
    var startDate: Date = Date()
    var endDate: Date = Date().addingTimeInterval(2 * 24 * 60 * 60) // 2 days later
    var registrationDate: Date = Date().addingTimeInterval(-1 * 24 * 60 * 60) // 1 day before start
    var eventType: Hackathon.HackathonType = .online
    var location: String = "" // For onsite/hybrid events
    
    // MARK: - Step 2 Properties (Eligibility & Teams)
    var eligibility: String = ""
    var rules: String = "" // Will be split by newlines into array
    var minTeamSize: Int = 2
    var maxTeamSize: Int = 5
    var hackathonCategories: Set<String> = []
    
    // MARK: - Step 3 Properties (Prizes)
    var prizes: [PrizeDraft] = []
    
    struct PrizeDraft {
        var image: UIImage?
        var description: String
    }
    
    // MARK: - Initialization
    private init() {
        // Private initializer for singleton
    }
    
    // MARK: - Public Methods
    
    /// Clear all stored draft data
    func clear() {
        bannerImage = nil
        name = ""
        tagline = ""
        description = ""
        startDate = Date()
        endDate = Date().addingTimeInterval(2 * 24 * 60 * 60)
        registrationDate = Date().addingTimeInterval(-1 * 24 * 60 * 60)
        eventType = .online
        location = ""
        eligibility = ""
        rules = ""
        minTeamSize = 2
        maxTeamSize = 5
        hackathonCategories.removeAll()
        prizes.removeAll()
    }
    
    /// Build a Hackathon object from the current draft data (uploads banner to Supabase)
    /// - Returns: A complete Hackathon struct ready to be saved
    func buildHackathon() async -> Hackathon {
        var bannerImageURL: String?
        if let image = bannerImage, let imageData = image.jpegData(compressionQuality: 0.8) {
            do {
                bannerImageURL = try await SupabaseDataService.shared.uploadHackathonBanner(imageData: imageData, fileName: "banner_\(UUID().uuidString).jpg")
            } catch {
                print("❌ Banner upload failed: \(error)")
            }
        }
        
        // Convert rules string to array (split by newlines)
        let rulesArray = rules
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        
        // Convert prizes to Hackathon.Prize array (upload images to Supabase)
        var hackathonPrizes: [Hackathon.Prize]?
        if !prizes.isEmpty {
            hackathonPrizes = []
            for (index, prize) in prizes.enumerated() {
                var imageURL = ""
                if let image = prize.image, let imageData = image.jpegData(compressionQuality: 0.8) {
                    do {
                        imageURL = try await SupabaseDataService.shared.uploadPrizeImage(
                            imageData: imageData,
                            fileName: "prize_\(index + 1)_\(UUID().uuidString).jpg"
                        )
                    } catch {
                        print("❌ Prize image upload failed: \(error)")
                    }
                }
                hackathonPrizes?.append(Hackathon.Prize(image: imageURL, description: prize.description))
            }
        }
        
        let currentOrg = OrganizationDataModel.shared.getCurrentOrganization()
        return Hackathon(
            bannerImage: bannerImageURL,
            name: name,
            tagline: tagline,
            description: description,
            dates: Hackathon.HackathonDates(start: startDate, end: endDate),
            lastRegistrationDate: registrationDate,
            type: eventType,
            eligibility: eligibility,
            rules: rulesArray,
            teamSize: maxTeamSize,
            featured: false,
            prizes: hackathonPrizes,
            registrationDeadline: registrationDate,
            maxParticipants: nil,
            currentParticipants: 0,
            location: location.isEmpty ? nil : location,
            organizer: currentOrg?.organizationName,
            organizerId: currentOrg?.id,
            categories: hackathonCategories.isEmpty ? nil : Array(hackathonCategories)
        )
    }
    
    /// Check if all required data is present for publishing
    /// - Returns: True if all required fields are filled
    func isComplete() -> Bool {
         return bannerImage != nil &&
             !name.isEmpty &&
               !description.isEmpty &&
               !eligibility.isEmpty &&
               !rules.isEmpty &&
               minTeamSize > 0 &&
               maxTeamSize >= minTeamSize
    }
    
    /// Get formatted team size string
    /// - Returns: Team size display string (e.g., "2-5 members")
    func getTeamSizeString() -> String {
        if minTeamSize == maxTeamSize {
            return "\(minTeamSize) member\(minTeamSize == 1 ? "" : "s")"
        } else {
            return "\(minTeamSize)-\(maxTeamSize) members"
        }
    }
    
    /// Get rules as numbered array
    /// - Returns: Array of rules split by newlines
    func getRulesArray() -> [String] {
        return rules
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
    }
}

// MARK: - Notification Names
extension Notification.Name {
    /// Posted when the user taps close on Hackathon Published to reset the form for creating another hackathon
    static let createHackathonShouldResetForm = Notification.Name("CreateHackathonShouldResetForm")
    
    /// Posted by hackathon detail tab VCs when their content height changes. userInfo: ["height": CGFloat, "viewController": UIViewController]
    static let hackathonTabContentHeightDidChange = Notification.Name("HackathonTabContentHeightDidChange")

    /// Posted when a user registers/unregisters for a hackathon. userInfo: ["hackathonId": UUID]
    static let hackathonRegistrationDidChange = Notification.Name("HackathonRegistrationDidChange")

    /// Posted when registration completes and we should return to details. userInfo: ["hackathonId": UUID]
    static let hackathonRegistrationCompleted = Notification.Name("HackathonRegistrationCompleted")
}

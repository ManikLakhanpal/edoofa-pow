//
//  Hackathon.swift
//  HackMate
//
//  Created by Manik Lakhanpal on 09/11/25.
//

import Foundation
import UIKit

// MARK: - Registration Status
enum RegistrationStatus {
    case open
    case closingSoon
    case closed
    case full
    case registered
    
    var badgeColor: UIColor {
        switch self {
        case .open:
            return UIColor(red: 0.30, green: 0.69, blue: 0.31, alpha: 1.0) // Green
        case .closingSoon:
            return UIColor(red: 1.0, green: 0.76, blue: 0.03, alpha: 1.0) // Yellow
        case .closed:
            return UIColor(red: 0.96, green: 0.26, blue: 0.21, alpha: 1.0) // Red
        case .full:
            return UIColor(red: 0.62, green: 0.62, blue: 0.62, alpha: 1.0) // Gray
        case .registered:
            return UIColor(red: 0.0, green: 0.72, blue: 0.67, alpha: 1.0) // Teal
        }
    }
    
    var text: String {
        switch self {
        case .open: return "Open"
        case .closingSoon: return "Closing Soon"
        case .closed: return "Closed"
        case .full: return "Full"
        case .registered: return "Registered"
        }
    }
    
    var ctaButtonTitle: String {
        switch self {
        case .open, .closingSoon: return "Register Now"
        case .closed: return "Closed"
        case .full: return "Full"
        case .registered: return "Registered"
        }
    }
    
    var ctaButtonColor: UIColor {
        switch self {
        case .open:
            return UIColor(red: 0.357, green: 0.388, blue: 0.917, alpha: 1.0) // Blue
        case .closingSoon:
            return UIColor(red: 1.0, green: 0.76, blue: 0.03, alpha: 1.0) // Yellow
        case .closed, .full:
            return UIColor(red: 0.62, green: 0.62, blue: 0.62, alpha: 1.0) // Gray
        case .registered:
            return UIColor(red: 0.45, green: 0.48, blue: 0.56, alpha: 1.0) // Gray (disabled look)
        }
    }
    
    var isEnabled: Bool {
        return self == .open || self == .closingSoon
    }
    
    /// Whether tapping the CTA on the detail screen should navigate to My Team tab
    var shouldNavigateToMyTeam: Bool {
        return self == .registered
    }
}

// MARK: - Hackathon Model
struct Hackathon: Codable, Identifiable, Equatable {
    let id: UUID
    var bannerImage: String?
    var name: String
    var tagline: String
    var description: String
    var dates: HackathonDates
    var lastRegistrationDate: Date?
    var type: HackathonType
    var eligibility: String
    var rules: [String]
    var teamSize: Int
    var featured: Bool
    var prizes: [Prize]?
    var createdAt: Date
    var updatedAt: Date?
    
    // New registration fields
    var registrationDeadline: Date?
    var maxParticipants: Int?
    var currentParticipants: Int?
    var location: String? // City or venue for offline/hybrid events
    var organizer: String? // Organization name
    var organizerId: UUID? // Organization (creator) id
    var totalPrize: String? // e.g., "₹10,000" or "$5,000"
    var categories: [String]? // e.g., ["AI/ML", "Web Dev", "Design"]
    var isCompleted: Bool   // true once results have been published

    struct HackathonDates: Codable {
        var start: Date
        var end: Date
    }
    
    struct Prize: Codable {
        var image: String
        var description: String
    }

    enum HackathonType: String, Codable {
        case online = "Online"
        case offline = "Onsite"
        case hybrid = "Hybrid"
    }
    
    // MARK: - Computed Properties
    var registrationStatus: RegistrationStatus {
        // Completed hackathons are always shown as closed
        if isCompleted { return .closed }

        // Check if full
        if let max = maxParticipants, let current = currentParticipants, current >= max {
            return .full
        }
        
        // Check deadline status
        guard let deadline = registrationDeadline else {
            return .open // No deadline means always open
        }
        
        let now = Date()
        if deadline < now {
            return .closed
        }
        
        // Check if closing soon (within 7 days)
        if let daysUntilDeadline = Calendar.current.dateComponents([.day], from: now, to: deadline).day,
           daysUntilDeadline < 7 {
            return .closingSoon
        }
        
        return .open
    }
    
    var deadlineText: String? {
        guard let deadline = registrationDeadline else { return nil }
        
        let now = Date()
        let components = Calendar.current.dateComponents([.day, .hour], from: now, to: deadline)
        
        if let days = components.day, days > 0 {
            if days > 30 {
                let formatter = DateFormatter()
                formatter.dateFormat = "MMM d"
                return "Reg closes \(formatter.string(from: deadline))"
            } else {
                return "Reg closes in \(days) day\(days == 1 ? "" : "s")"
            }
        } else if let hours = components.hour, hours > 0 {
            return "Reg closes in \(hours) hour\(hours == 1 ? "" : "s")"
        } else {
            return "Registration closed"
        }
    }
    
    var seatsText: String? {
        guard let max = maxParticipants else { return nil }
        
        if let current = currentParticipants {
            let remaining = max - current
            if remaining <= 10 && remaining > 0 {
                return "\(remaining) seat\(remaining == 1 ? "" : "s") left"
            } else if remaining <= 0 {
                return "Full (\(current)/\(max))"
            } else {
                return "\(current)/\(max) filled"
            }
        } else {
            return "\(max) seats"
        }
    }

    // MARK: - Initializer
    init(
        bannerImage: String? = nil,
        name: String,
        tagline: String,
        description: String,
        dates: HackathonDates,
        lastRegistrationDate: Date? = nil,
        type: HackathonType,
        eligibility: String,
        rules: [String],
        teamSize: Int,
        featured: Bool,
        prizes: [Prize]? = nil,
        registrationDeadline: Date? = nil,
        maxParticipants: Int? = nil,
        currentParticipants: Int? = nil,
        location: String? = nil,
        organizer: String? = nil,
        organizerId: UUID? = nil,
        totalPrize: String? = nil,
        categories: [String]? = nil,
        isCompleted: Bool = false
    ) {
        self.id = UUID()
        self.bannerImage = bannerImage
        self.name = name
        self.tagline = tagline
        self.description = description
        self.dates = dates
        self.lastRegistrationDate = lastRegistrationDate
        self.type = type
        self.eligibility = eligibility
        self.rules = rules
        self.teamSize = teamSize
        self.featured = featured
        self.prizes = prizes
        self.createdAt = Date()
        self.updatedAt = nil
        self.registrationDeadline = registrationDeadline
        self.maxParticipants = maxParticipants
        self.currentParticipants = currentParticipants
        self.location = location
        self.organizer = organizer
        self.organizerId = organizerId
        self.totalPrize = totalPrize
        self.categories = categories
        self.isCompleted = isCompleted
    }

    /// Init for loading from Supabase (preserves id)
    init(id: UUID, bannerImage: String? = nil, name: String, tagline: String, description: String, dates: HackathonDates, lastRegistrationDate: Date? = nil, type: HackathonType, eligibility: String, rules: [String], teamSize: Int, featured: Bool, prizes: [Prize]? = nil, createdAt: Date = Date(), updatedAt: Date? = nil, registrationDeadline: Date? = nil, maxParticipants: Int? = nil, currentParticipants: Int? = nil, location: String? = nil, organizer: String? = nil, organizerId: UUID? = nil, totalPrize: String? = nil, categories: [String]? = nil, isCompleted: Bool = false) {
        self.id = id
        self.bannerImage = bannerImage
        self.name = name
        self.tagline = tagline
        self.description = description
        self.dates = dates
        self.lastRegistrationDate = lastRegistrationDate
        self.type = type
        self.eligibility = eligibility
        self.rules = rules
        self.teamSize = teamSize
        self.featured = featured
        self.prizes = prizes
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.registrationDeadline = registrationDeadline
        self.maxParticipants = maxParticipants
        self.currentParticipants = currentParticipants
        self.location = location
        self.organizer = organizer
        self.organizerId = organizerId
        self.totalPrize = totalPrize
        self.categories = categories
        self.isCompleted = isCompleted
    }

    static func == (lhs: Hackathon, rhs: Hackathon) -> Bool {
        return lhs.id == rhs.id
    }
}


// MARK: - Hackathon Data Model
class HackathonDataModel {

    static let shared = HackathonDataModel()

    private var hackathons: [Hackathon] = []

    private init() {}

    // MARK: - Public Methods

    func getAllHackathons() -> [Hackathon] {
        return hackathons
    }

    func getHackathon(by id: UUID) -> Hackathon? {
        return hackathons.first(where: { $0.id == id })
    }

    func getFeaturedHackathons() -> [Hackathon] {
        return hackathons.filter { $0.featured }
    }

    func getUpcomingHackathons() -> [Hackathon] {
        let now = Date()
        return hackathons.filter { $0.dates.start > now }
    }

    func getActiveHackathons() -> [Hackathon] {
        let now = Date()
        return hackathons.filter { $0.dates.start <= now && $0.dates.end >= now }
    }

    // MARK: - CREATE

    func addHackathon(_ hackathon: Hackathon) {
        hackathons.append(hackathon)
    }

    /// Add hackathon to Supabase and cache (async)
    func addHackathonInSupabase(_ hackathon: Hackathon) async throws {
        try await SupabaseDataService.shared.insertHackathon(hackathon)
        addHackathon(hackathon)
    }

    /// Fetch all hackathons from Supabase into cache
    func fetchHackathonsFromSupabase() async throws {
        hackathons = try await SupabaseDataService.shared.fetchHackathons()
    }

    func createHackathon(
        bannerImage: String? = nil,
        name: String,
        tagline: String,
        description: String,
        dates: Hackathon.HackathonDates,
        type: Hackathon.HackathonType,
        eligibility: String,
        rules: [String],
        teamSize: Int,
        featured: Bool,
        prizes: [Hackathon.Prize]? = nil
    ) -> Hackathon {
        let currentOrganization = OrganizationDataModel.shared.getCurrentOrganization()
        let newHackathon = Hackathon(
            bannerImage: bannerImage,
            name: name,
            tagline: tagline,
            description: description,
            dates: dates,
            type: type,
            eligibility: eligibility,
            rules: rules,
            teamSize: teamSize,
            featured: featured,
            prizes: prizes,
            organizer: currentOrganization?.organizationName,
            organizerId: currentOrganization?.id
        )
        hackathons.append(newHackathon)
        return newHackathon
    }

    // MARK: - UPDATE

    func updateHackathon(_ hackathon: Hackathon) {
        if let index = hackathons.firstIndex(where: { $0.id == hackathon.id }) {
            hackathons[index] = hackathon
            hackathons[index].updatedAt = Date()
        }
    }

    /// Persist hackathon update to Supabase (async)
    func updateHackathonInSupabase(_ hackathon: Hackathon) async throws {
        try await SupabaseDataService.shared.updateHackathon(hackathon)
        updateHackathon(hackathon)
    }

    func updateHackathon(
        id: UUID,
        newBannerImage: String? = nil,
        newName: String? = nil,
        newTagline: String? = nil,
        newDescription: String? = nil,
        newDates: Hackathon.HackathonDates? = nil,
        newType: Hackathon.HackathonType? = nil,
        newEligibility: String? = nil,
        newRules: [String]? = nil,
        newTeamSize: Int? = nil,
        isFeatured: Bool? = nil,
        newPrizes: [Hackathon.Prize]? = nil
    ) -> Bool {
        guard let index = hackathons.firstIndex(where: { $0.id == id }) else {
            return false
        }

        if let newBannerImage = newBannerImage { hackathons[index].bannerImage = newBannerImage }
        if let newName = newName { hackathons[index].name = newName }
        if let newTagline = newTagline { hackathons[index].tagline = newTagline }
        if let newDescription = newDescription { hackathons[index].description = newDescription }
        if let newDates = newDates { hackathons[index].dates = newDates }
        if let newType = newType { hackathons[index].type = newType }
        if let newEligibility = newEligibility { hackathons[index].eligibility = newEligibility }
        if let newRules = newRules { hackathons[index].rules = newRules }
        if let newTeamSize = newTeamSize { hackathons[index].teamSize = newTeamSize }
        if let isFeatured = isFeatured { hackathons[index].featured = isFeatured }
        if let newPrizes = newPrizes { hackathons[index].prizes = newPrizes }

        hackathons[index].updatedAt = Date()
        return true
    }

    // MARK: - DELETE

    func deleteHackathon(by id: UUID) -> Bool {
        guard let index = hackathons.firstIndex(where: { $0.id == id }) else {
            return false
        }
        hackathons.remove(at: index)
        return true
    }

    /// Mark hackathon as completed in Supabase and update local cache
    func markCompletedInSupabase(_ hackathonId: UUID) async throws {
        try await SupabaseDataService.shared.markHackathonCompleted(hackathonId)
        if let i = hackathons.firstIndex(where: { $0.id == hackathonId }) {
            hackathons[i].isCompleted = true
        }
    }

    /// Delete hackathon from Supabase (async)
    func deleteHackathonInSupabase(by id: UUID) async throws -> Bool {
        try await SupabaseDataService.shared.deleteHackathon(id: id)
        return deleteHackathon(by: id)
    }

    // MARK: - UTILITIES

    func clearAll() {
        hackathons.removeAll()
    }

    /// Force reload from Supabase (used after data reset)
    func forceReloadFromSampleData() async {
        do {
            hackathons = try await SupabaseDataService.shared.fetchHackathons()
            print("🔄 HackathonDataModel force reloaded \(hackathons.count) hackathons")
        } catch {
            print("❌ HackathonDataModel fetch failed: \(error)")
        }
    }
}

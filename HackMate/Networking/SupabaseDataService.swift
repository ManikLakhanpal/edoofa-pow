//
//  SupabaseDataService.swift
//  HackMate
//
//  Supabase database CRUD operations. Uses snake_case for DB columns.
//

import Foundation
import Supabase
import Auth

// MARK: - JSON Coding Helpers

private let supabaseDecoder: JSONDecoder = {
    let d = JSONDecoder()
    d.keyDecodingStrategy = .convertFromSnakeCase
    d.dateDecodingStrategy = .custom { decoder in
        let container = try decoder.singleValueContainer()
        let dateString = try container.decode(String.self)
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = formatter.date(from: dateString) { return date }
        formatter.formatOptions = [.withInternetDateTime]
        if let date = formatter.date(from: dateString) { return date }
        throw DecodingError.dataCorruptedError(in: container, debugDescription: "Invalid date: \(dateString)")
    }
    return d
}()

private let supabaseEncoder: JSONEncoder = {
    let e = JSONEncoder()
    e.keyEncodingStrategy = .convertToSnakeCase
    e.dateEncodingStrategy = .iso8601
    return e
}()

// MARK: - Database Row DTOs (match Postgres schema)

struct UserRow: Codable {
    let id: UUID
    var authUserId: UUID?
    var fullName: String
    var username: String
    var email: String
    var bio: String?
    var skills: [String]?
    var github: String?
    var linkedin: String?
    var twitter: String?
    var website: String?
    var createdAt: Date?
    var updatedAt: Date?

    enum CodingKeys: String, CodingKey {
        case id, username, email, bio, skills, github, linkedin, twitter, website
        case authUserId = "auth_user_id"
        case fullName = "full_name"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }
}

struct OrganizationRow: Codable {
    let id: UUID
    var authUserId: UUID?
    var organizationName: String
    var email: String
    var contactEmail: String
    var description: String?
    var website: String?
    var officeEmail: String?
    var github: String?
    var linkedin: String?
    var twitter: String?
    var logo: String?
    var verified: Bool
    var createdAt: Date?
    var updatedAt: Date?

    enum CodingKeys: String, CodingKey {
        case id, email, description, website, github, linkedin, twitter, logo, verified
        case authUserId = "auth_user_id"
        case organizationName = "organization_name"
        case contactEmail = "contact_email"
        case officeEmail = "office_email"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }
}

struct HackathonRow: Codable {
    let id: UUID
    var bannerImage: String?
    var name: String
    var tagline: String
    var description: String
    var startDate: Date
    var endDate: Date
    var lastRegistrationDate: Date?
    var registrationDeadline: Date?
    var type: String
    var eligibility: String
    var rules: [String]
    var teamSize: Int
    var featured: Bool
    var prizes: [[String: String]]?  // [{image, description}]
    var maxParticipants: Int?
    var currentParticipants: Int?
    var location: String?
    var organizer: String?
    var organizerId: UUID?
    var totalPrize: String?
    var categories: [String]?
    var isCompleted: Bool?   // nil for pre-migration rows — treated as false
    var createdAt: Date?
    var updatedAt: Date?

    enum CodingKeys: String, CodingKey {
        case id, name, tagline, description, eligibility, rules, type
        case bannerImage = "banner_image"
        case startDate = "start_date"
        case endDate = "end_date"
        case lastRegistrationDate = "last_registration_date"
        case registrationDeadline = "registration_deadline"
        case teamSize = "team_size"
        case featured
        case prizes
        case maxParticipants = "max_participants"
        case currentParticipants = "current_participants"
        case location
        case organizer
        case organizerId = "organizer_id"
        case totalPrize = "total_prize"
        case categories
        case isCompleted = "is_completed"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }

    // Custom encode: omit is_completed entirely when nil so pre-migration Supabase
    // inserts/updates don't send a column that might not exist yet.
    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encodeIfPresent(bannerImage, forKey: .bannerImage)
        try c.encode(name, forKey: .name)
        try c.encode(tagline, forKey: .tagline)
        try c.encode(description, forKey: .description)
        try c.encode(startDate, forKey: .startDate)
        try c.encode(endDate, forKey: .endDate)
        try c.encodeIfPresent(lastRegistrationDate, forKey: .lastRegistrationDate)
        try c.encodeIfPresent(registrationDeadline, forKey: .registrationDeadline)
        try c.encode(type, forKey: .type)
        try c.encode(eligibility, forKey: .eligibility)
        try c.encode(rules, forKey: .rules)
        try c.encode(teamSize, forKey: .teamSize)
        try c.encode(featured, forKey: .featured)
        try c.encodeIfPresent(prizes, forKey: .prizes)
        try c.encodeIfPresent(maxParticipants, forKey: .maxParticipants)
        try c.encodeIfPresent(currentParticipants, forKey: .currentParticipants)
        try c.encodeIfPresent(location, forKey: .location)
        try c.encodeIfPresent(organizer, forKey: .organizer)
        try c.encodeIfPresent(organizerId, forKey: .organizerId)
        try c.encodeIfPresent(totalPrize, forKey: .totalPrize)
        try c.encodeIfPresent(categories, forKey: .categories)
        // Only encode is_completed once migration is applied (value is non-nil)
        if let isCompleted = isCompleted {
            try c.encode(isCompleted, forKey: .isCompleted)
        }
        try c.encodeIfPresent(createdAt, forKey: .createdAt)
        try c.encodeIfPresent(updatedAt, forKey: .updatedAt)
    }
}

struct TeamRow: Codable {
    let id: UUID
    var name: String
    var hackathonId: UUID?
    var leaderId: UUID
    var memberIds: [UUID]
    var description: String?
    var teamIcon: String?
    var createdAt: Date?
    var updatedAt: Date?

    enum CodingKeys: String, CodingKey {
        case id, name, description
        case hackathonId = "hackathon_id"
        case leaderId = "leader_id"
        case memberIds = "member_ids"
        case teamIcon = "team_icon"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }
}

struct TeamMemberRow: Codable {
    let id: UUID
    var teamId: UUID
    var userId: UUID
    var role: String
    var joinedAt: Date

    enum CodingKeys: String, CodingKey {
        case id, role
        case teamId = "team_id"
        case userId = "user_id"
        case joinedAt = "joined_at"
    }
}

struct TeamJoinRequestRow: Codable {
    let id: UUID
    var teamId: UUID
    var userId: UUID
    var status: String
    var requestedAt: Date
    var respondedAt: Date?

    enum CodingKeys: String, CodingKey {
        case id, status
        case teamId = "team_id"
        case userId = "user_id"
        case requestedAt = "requested_at"
        case respondedAt = "responded_at"
    }
}

struct SubmissionRow: Codable {
    let id: UUID
    var hackathonId: UUID
    var teamId: UUID
    var title: String
    var description: String
    var githubRepoLink: String?
    var demoLink: String?
    var status: String
    var submittedAt: Date?
    var updatedAt: Date?

    enum CodingKeys: String, CodingKey {
        case id, title, description, status
        case hackathonId = "hackathon_id"
        case teamId = "team_id"
        case githubRepoLink = "github_repo_link"
        case demoLink = "demo_link"
        case submittedAt = "submitted_at"
        case updatedAt = "updated_at"
    }

    // Custom encoder so nil optionals are sent as explicit JSON null.
    // The synthesized encoder uses encodeIfPresent which omits nil keys,
    // meaning cleared optional fields would never be cleared in Supabase.
    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(hackathonId, forKey: .hackathonId)
        try c.encode(teamId, forKey: .teamId)
        try c.encode(title, forKey: .title)
        try c.encode(description, forKey: .description)
        try c.encode(status, forKey: .status)
        // Encode optionals explicitly — nil becomes JSON null, not an omitted key.
        try c.encode(githubRepoLink, forKey: .githubRepoLink)
        try c.encode(demoLink, forKey: .demoLink)
        try c.encodeIfPresent(submittedAt, forKey: .submittedAt)
        try c.encodeIfPresent(updatedAt, forKey: .updatedAt)
    }
}

struct ResultRow: Codable {
    let id: UUID
    var teamName: String
    var projectTitle: String
    var awardTitle: String
    var awardCategory: String?
    var hackathonId: UUID?
    var teamLogo: String?
    var projectDescription: String?
    var position: Int?
    var dateAwarded: Date?

    enum CodingKeys: String, CodingKey {
        case id, position
        case teamName = "team_name"
        case projectTitle = "project_title"
        case awardTitle = "award_title"
        case awardCategory = "award_category"
        case hackathonId = "hackathon_id"
        case teamLogo = "team_logo"
        case projectDescription = "project_description"
        case dateAwarded = "date_awarded"
    }
}

struct NotificationRow: Codable {
    let id: UUID
    var userId: UUID?
    var username: String
    var title: String
    var message: String
    var type: String
    var isRead: Bool
    var actionTitle: String?
    var relatedId: UUID?
    var createdAt: Date?

    enum CodingKeys: String, CodingKey {
        case id, username, title, message, type, actionTitle
        case userId = "user_id"
        case isRead = "is_read"
        case relatedId = "related_id"
        case createdAt = "created_at"
    }
}

struct HackathonAnnouncementRow: Codable {
    let id: UUID
    var hackathonId: UUID
    var authorName: String
    var title: String
    var message: String
    var createdAt: Date?

    enum CodingKeys: String, CodingKey {
        case id, message, title
        case hackathonId = "hackathon_id"
        case authorName = "author_name"
        case createdAt = "created_at"
    }

    init(id: UUID, hackathonId: UUID, authorName: String, title: String, message: String, createdAt: Date?) {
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
        title = (try? c.decodeIfPresent(String.self, forKey: .title)) ?? ""
        message = try c.decode(String.self, forKey: .message)
        createdAt = try? c.decode(Date.self, forKey: .createdAt)
    }
}

private struct LegacyHackathonAnnouncementInsertRow: Codable {
    let id: UUID
    var hackathonId: UUID
    var authorName: String
    var message: String
    var createdAt: Date?

    enum CodingKeys: String, CodingKey {
        case id, message
        case hackathonId = "hackathon_id"
        case authorName = "author_name"
        case createdAt = "created_at"
    }
}

struct AttachmentRow: Codable {
    let id: UUID
    var url: String
    var fileName: String?
    var fileType: String?
    var uploadedAt: Date?

    enum CodingKeys: String, CodingKey {
        case id, url
        case fileName = "file_name"
        case fileType = "file_type"
        case uploadedAt = "uploaded_at"
    }
}

// MARK: - SupabaseDataService

final class SupabaseDataService {

    static let shared = SupabaseDataService()
    private let client: SupabaseClient

    private init() {
        client = SupabaseManager.shared.client
    }

    // MARK: - Users

    func fetchUsers() async throws -> [User] {
        let rows: [UserRow] = try await client.from("users").select().execute().value
        return rows.map { rowToUser($0) }
    }

    func fetchUser(id: UUID) async throws -> User? {
        let rows: [UserRow] = try await client.from("users").select().eq("id", value: id.uuidString).execute().value
        return rows.first.map { rowToUser($0) }
    }

    func fetchUserByAuthId(_ authUserId: UUID) async throws -> User? {
        let rows: [UserRow] = try await client.from("users").select().eq("auth_user_id", value: authUserId.uuidString).execute().value
        return rows.first.map { rowToUser($0) }
    }

    /// Fetch a user by username — case-insensitive so "ketan", "Ketan", "KETAN" all match.
    func fetchUserByUsername(_ username: String) async throws -> User? {
        let rows: [UserRow] = try await client.from("users").select().ilike("username", value: username).execute().value
        return rows.first.map { rowToUser($0) }
    }

    /// Sync participant: fetch or create user by auth.uid(), returns (user, created)
    func syncParticipant(authUserId: UUID, email: String, fullName: String, username: String, bio: String? = nil, skills: [String] = [], github: String? = nil, linkedin: String? = nil, twitter: String? = nil) async throws -> (User, Bool) {
        if let existing = try await fetchUserByAuthId(authUserId) {
            return (existing, false)
        }
        let user = User(id: UUID(), fullName: fullName, username: username, email: email, bio: bio, skills: skills, github: github, linkedIn: linkedin, twitter: twitter)
        try await insertUser(user, authUserId: authUserId)
        return (user, true)
    }

    /// Sync organizer: fetch or create org by auth.uid(), returns (org, created). When org exists, updates it with new data.
    func syncOrganizer(authUserId: UUID, email: String, organizationName: String, contactEmail: String, description: String? = nil, website: String? = nil, github: String? = nil, linkedin: String? = nil, twitter: String? = nil) async throws -> (Organization, Bool) {
        if let existing = try await fetchOrganizationByAuthId(authUserId) {
            let updated = Organization(
                id: existing.id,
                organizationName: organizationName,
                email: email,
                contactEmail: contactEmail,
                description: description,
                website: website,
                officeEmail: existing.officeEmail,
                github: github,
                linkedIn: linkedin,
                twitter: twitter,
                logo: existing.logo,
                verified: existing.verified
            )
            try await updateOrganization(updated)
            return (updated, false)
        }
        let org = Organization(organizationName: organizationName, email: email, password: "", contactEmail: contactEmail, description: description, website: website, github: github, linkedIn: linkedin, twitter: twitter)
        try await insertOrganization(org, authUserId: authUserId)
        return (Organization(id: org.id, organizationName: org.organizationName, email: org.email, contactEmail: org.contactEmail, description: org.description, website: org.website, github: org.github, linkedIn: org.linkedIn, twitter: org.twitter, logo: org.logo, verified: org.verified), true)
    }

    func insertUser(_ user: User, authUserId: UUID) async throws {
        let row = UserRow(
            id: user.id,
            authUserId: authUserId,
            fullName: user.fullName,
            username: user.username,
            email: user.email,
            bio: user.bio,
            skills: user.skills,
            github: user.github,
            linkedin: user.linkedIn,
            twitter: user.twitter,
            website: user.website,
            createdAt: nil,
            updatedAt: nil
        )
        try await client.from("users").insert(row).execute()
    }

    func upsertUser(_ user: User, authUserId: UUID) async throws {
        let row = UserRow(
            id: user.id,
            authUserId: authUserId,
            fullName: user.fullName,
            username: user.username,
            email: user.email,
            bio: user.bio,
            skills: user.skills,
            github: user.github,
            linkedin: user.linkedIn,
            twitter: user.twitter,
            website: user.website,
            createdAt: nil,
            updatedAt: Date()
        )
        try await client.from("users").upsert(row).execute()
    }

    func updateUser(_ user: User) async throws {
        try await client.from("users").update(userToRow(user)).eq("id", value: user.id.uuidString).execute()
    }

    private func userToRow(_ user: User) -> UserRow {
        UserRow(
            id: user.id,
            authUserId: nil,
            fullName: user.fullName,
            username: user.username,
            email: user.email,
            bio: user.bio,
            skills: user.skills,
            github: user.github,
            linkedin: user.linkedIn,
            twitter: user.twitter,
            website: user.website,
            createdAt: nil,
            updatedAt: nil
        )
    }

    private func rowToUser(_ row: UserRow) -> User {
        User(
            id: row.id,
            fullName: row.fullName,
            username: row.username,
            email: row.email,
            bio: row.bio,
            skills: row.skills ?? [],
            github: row.github,
            linkedIn: row.linkedin,
            twitter: row.twitter,
            website: row.website
        )
    }

    // MARK: - Organizations

    func fetchOrganizations() async throws -> [Organization] {
        let rows: [OrganizationRow] = try await client.from("organizations").select().execute().value
        return rows.map { rowToOrganization($0) }
    }

    func fetchOrganization(id: UUID) async throws -> Organization? {
        let rows: [OrganizationRow] = try await client.from("organizations").select().eq("id", value: id.uuidString).execute().value
        return rows.first.map { rowToOrganization($0) }
    }

    func fetchOrganizationByAuthId(_ authUserId: UUID) async throws -> Organization? {
        let rows: [OrganizationRow] = try await client.from("organizations").select().eq("auth_user_id", value: authUserId.uuidString).execute().value
        return rows.first.map { rowToOrganization($0) }
    }

    func insertOrganization(_ org: Organization, authUserId: UUID) async throws {
        let row = OrganizationRow(
            id: org.id,
            authUserId: authUserId,
            organizationName: org.organizationName,
            email: org.email,
            contactEmail: org.contactEmail,
            description: org.description,
            website: org.website,
            officeEmail: org.officeEmail,
            github: org.github,
            linkedin: org.linkedIn,
            twitter: org.twitter,
            logo: org.logo,
            verified: org.verified,
            createdAt: nil,
            updatedAt: nil
        )
        try await client.from("organizations").insert(row).execute()
    }

    func updateOrganization(_ org: Organization) async throws {
        try await client.from("organizations").update(orgToRow(org)).eq("id", value: org.id.uuidString).execute()
    }

    private func orgToRow(_ org: Organization) -> OrganizationRow {
        OrganizationRow(
            id: org.id,
            authUserId: nil,
            organizationName: org.organizationName,
            email: org.email,
            contactEmail: org.contactEmail,
            description: org.description,
            website: org.website,
            officeEmail: org.officeEmail,
            github: org.github,
            linkedin: org.linkedIn,
            twitter: org.twitter,
            logo: org.logo,
            verified: org.verified,
            createdAt: nil,
            updatedAt: nil
        )
    }

    private func rowToOrganization(_ row: OrganizationRow) -> Organization {
        Organization(
            id: row.id,
            organizationName: row.organizationName,
            email: row.email,
            contactEmail: row.contactEmail,
            description: row.description,
            website: row.website,
            officeEmail: row.officeEmail,
            github: row.github,
            linkedIn: row.linkedin,
            twitter: row.twitter,
            logo: row.logo,
            verified: row.verified
        )
    }

    // MARK: - Hackathons

    func fetchHackathons() async throws -> [Hackathon] {
        let rows: [HackathonRow] = try await client.from("hackathons").select().execute().value
        return rows.map { rowToHackathon($0) }
    }

    func fetchHackathon(id: UUID) async throws -> Hackathon? {
        let rows: [HackathonRow] = try await client.from("hackathons").select().eq("id", value: id.uuidString).execute().value
        return rows.first.map { rowToHackathon($0) }
    }

    func insertHackathon(_ hackathon: Hackathon) async throws {
        try await client.from("hackathons").insert(hackathonToRow(hackathon)).execute()
    }

    func updateHackathon(_ hackathon: Hackathon) async throws {
        try await client.from("hackathons").update(hackathonToRow(hackathon)).eq("id", value: hackathon.id.uuidString).execute()
    }

    func deleteHackathon(id: UUID) async throws {
        try await client.from("hackathons").delete().eq("id", value: id.uuidString).execute()
    }

    private func hackathonToRow(_ h: Hackathon) -> HackathonRow {
        let prizesJson: [[String: String]]? = h.prizes?.map { ["image": $0.image, "description": $0.description] }
        return HackathonRow(
            id: h.id,
            bannerImage: h.bannerImage,
            name: h.name,
            tagline: h.tagline,
            description: h.description,
            startDate: h.dates.start,
            endDate: h.dates.end,
            lastRegistrationDate: h.lastRegistrationDate,
            registrationDeadline: h.registrationDeadline,
            type: h.type.rawValue,
            eligibility: h.eligibility,
            rules: h.rules,
            teamSize: h.teamSize,
            featured: h.featured,
            prizes: prizesJson,
            maxParticipants: h.maxParticipants,
            currentParticipants: h.currentParticipants,
            location: h.location,
            organizer: h.organizer,
            organizerId: h.organizerId,
            totalPrize: h.totalPrize,
            categories: h.categories,
            isCompleted: nil,   // NOT sent to Supabase; managed via markHackathonCompleted()
            createdAt: h.createdAt,
            updatedAt: h.updatedAt
        )
    }

    /// Converts a HackathonRow to Hackathon (used by edge function response decoding).
    static func hackathon(from row: HackathonRow) -> Hackathon {
        let prizes: [Hackathon.Prize]? = row.prizes?.map { Hackathon.Prize(image: $0["image"] ?? "", description: $0["description"] ?? "") }
        let type = Hackathon.HackathonType(rawValue: row.type) ?? .online
        return Hackathon(
            id: row.id,
            bannerImage: row.bannerImage,
            name: row.name,
            tagline: row.tagline,
            description: row.description,
            dates: Hackathon.HackathonDates(start: row.startDate, end: row.endDate),
            lastRegistrationDate: row.lastRegistrationDate,
            type: type,
            eligibility: row.eligibility,
            rules: row.rules,
            teamSize: row.teamSize,
            featured: row.featured,
            prizes: prizes,
            createdAt: row.createdAt ?? Date(),
            updatedAt: row.updatedAt,
            registrationDeadline: row.registrationDeadline,
            maxParticipants: row.maxParticipants,
            currentParticipants: row.currentParticipants,
            location: row.location,
            organizer: row.organizer,
            organizerId: row.organizerId,
            totalPrize: row.totalPrize,
            categories: row.categories,
            isCompleted: row.isCompleted ?? false
        )
    }

    private func rowToHackathon(_ row: HackathonRow) -> Hackathon {
        Self.hackathon(from: row)
    }

    /// Converts a TeamRow to Team (used by edge function response decoding).
    static func team(from row: TeamRow) -> Team {
        Team(
            id: row.id,
            name: row.name,
            hackathonId: row.hackathonId,
            leaderId: row.leaderId,
            memberIds: row.memberIds,
            description: row.description,
            teamMembers: nil,
            teamIcon: row.teamIcon,
            createdAt: row.createdAt ?? Date(),
            updatedAt: row.updatedAt
        )
    }

    // MARK: - Storage (banner upload)

    func uploadHackathonBanner(imageData: Data, fileName: String) async throws -> String {
        let path = "\(UUID().uuidString)_\(fileName)"
        _ = try await client.storage.from("hackathon-banners").upload(
            path: path,
            file: imageData,
            options: FileOptions(contentType: "image/jpeg")
        )
        return try client.storage.from("hackathon-banners").getPublicURL(path: path).absoluteString
    }

    func uploadTeamIcon(imageData: Data, fileName: String) async throws -> String {
        let path = "\(UUID().uuidString)_\(fileName)"
        _ = try await client.storage.from("team-icons").upload(path: path, file: imageData)
        return try client.storage.from("team-icons").getPublicURL(path: path).absoluteString
    }

    func uploadPrizeImage(imageData: Data, fileName: String) async throws -> String {
        let path = "\(UUID().uuidString)_\(fileName)"
        _ = try await client.storage.from("hackathon-prizes").upload(
            path: path,
            file: imageData,
            options: FileOptions(contentType: "image/jpeg")
        )
        return try client.storage.from("hackathon-prizes").getPublicURL(path: path).absoluteString
    }

    // MARK: - Teams

    func fetchTeams() async throws -> [Team] {
        let rows: [TeamRow] = try await client.from("teams").select().execute().value
        return rows.map { rowToTeam($0) }
    }

    func fetchTeam(id: UUID) async throws -> Team? {
        let rows: [TeamRow] = try await client.from("teams").select().eq("id", value: id.uuidString).execute().value
        return rows.first.map { rowToTeam($0) }
    }

    func fetchTeams(forHackathon hackathonId: UUID) async throws -> [Team] {
        let rows: [TeamRow] = try await client
            .from("teams")
            .select()
            .eq("hackathon_id", value: hackathonId.uuidString)
            .execute()
            .value
        return rows.map { rowToTeam($0) }
    }
    /// Fetches all teams where the given user is the leader or a member.
    func fetchUserTeams(userId: UUID) async throws -> [Team] {
        let query = "leader_id.eq.\(userId.uuidString),member_ids.cs.{\(userId.uuidString)}"
        let rows: [TeamRow] = try await client.from("teams").select().or(query).execute().value
        return rows.map { rowToTeam($0) }
    }

    func insertTeam(_ team: Team) async throws {
        try await client.from("teams").insert(teamToRow(team)).execute()
    }

    func updateTeam(_ team: Team) async throws {
        try await client.from("teams").update(teamToRow(team)).eq("id", value: team.id.uuidString).execute()
    }

    func deleteTeam(id: UUID) async throws {
        try await client.from("teams").delete().eq("id", value: id.uuidString).execute()
    }

    private func teamToRow(_ t: Team) -> TeamRow {
        TeamRow(
            id: t.id,
            name: t.name,
            hackathonId: t.hackathonId,
            leaderId: t.leaderId,
            memberIds: t.memberIds,
            description: t.description,
            teamIcon: t.teamIcon,
            createdAt: t.createdAt,
            updatedAt: t.updatedAt
        )
     }

    private func rowToTeam(_ row: TeamRow) -> Team {
        Self.team(from: row)
    }

    // MARK: - Team Members

    func fetchTeamMembers() async throws -> [TeamMember] {
        let rows: [TeamMemberRow] = try await client.from("team_members").select().execute().value
        return rows.map { rowToTeamMember($0) }
    }

    func insertTeamMember(_ member: TeamMember) async throws {
        try await client.from("team_members").insert(teamMemberToRow(member)).execute()
    }

    func deleteTeamMember(id: UUID) async throws {
        try await client.from("team_members").delete().eq("id", value: id.uuidString).execute()
    }

    func deleteTeamMembers(teamId: UUID) async throws {
        try await client.from("team_members").delete().eq("team_id", value: teamId.uuidString).execute()
    }

    private func teamMemberToRow(_ m: TeamMember) -> TeamMemberRow {
        TeamMemberRow(id: m.id, teamId: m.teamId, userId: m.userId, role: m.role.rawValue, joinedAt: m.joinedAt)
    }

    private func rowToTeamMember(_ row: TeamMemberRow) -> TeamMember {
        TeamMember(id: row.id, teamId: row.teamId, userId: row.userId, role: TeamMember.TeamRole(rawValue: row.role) ?? .member, joinedAt: row.joinedAt)
    }

    // MARK: - Team Join Requests

    func fetchTeamJoinRequests() async throws -> [TeamJoinRequest] {
        let rows: [TeamJoinRequestRow] = try await client.from("team_join_requests").select().execute().value
        return rows.map { rowToJoinRequest($0) }
    }

    func insertTeamJoinRequest(_ request: TeamJoinRequest) async throws {
        try await client.from("team_join_requests").insert(joinRequestToRow(request)).execute()
    }

    func updateTeamJoinRequest(_ request: TeamJoinRequest) async throws {
        try await client.from("team_join_requests").update(joinRequestToRow(request)).eq("id", value: request.id.uuidString).execute()
    }

    func deleteTeamJoinRequests(teamId: UUID) async throws {
        try await client.from("team_join_requests").delete().eq("team_id", value: teamId.uuidString).execute()
    }

    private func joinRequestToRow(_ r: TeamJoinRequest) -> TeamJoinRequestRow {
        TeamJoinRequestRow(id: r.id, teamId: r.teamId, userId: r.userId, status: r.status.rawValue, requestedAt: r.requestedAt, respondedAt: r.respondedAt)
    }

    private func rowToJoinRequest(_ row: TeamJoinRequestRow) -> TeamJoinRequest {
        TeamJoinRequest(id: row.id, teamId: row.teamId, userId: row.userId, status: TeamJoinRequest.RequestStatus(rawValue: row.status) ?? .pending, requestedAt: row.requestedAt, respondedAt: row.respondedAt)
    }

    // MARK: - Submissions

    func fetchSubmissions() async throws -> [Submission] {
        let rows: [SubmissionRow] = try await client.from("submissions").select().execute().value
        return rows.map { rowToSubmission($0) }
    }

    func fetchSubmissions(forHackathon hackathonId: UUID) async throws -> [Submission] {
        let rows: [SubmissionRow] = try await client
            .from("submissions")
            .select()
            .eq("hackathon_id", value: hackathonId.uuidString)
            .execute()
            .value
        return rows.map { rowToSubmission($0) }
    }

    func insertSubmission(_ s: Submission) async throws {
        try await client.from("submissions").insert(submissionToRow(s)).execute()
    }

    func updateSubmission(_ s: Submission) async throws {
        try await client.from("submissions").update(submissionToRow(s)).eq("id", value: s.id.uuidString).execute()
    }

    func deleteSubmission(id: UUID) async throws {
        try await client.from("submissions").delete().eq("id", value: id.uuidString).execute()
    }

    private func submissionToRow(_ s: Submission) -> SubmissionRow {
        SubmissionRow(id: s.id, hackathonId: s.hackathonId, teamId: s.teamId, title: s.title, description: s.description, githubRepoLink: s.githubRepoLink, demoLink: s.demoLink, status: s.status.rawValue, submittedAt: s.submittedAt, updatedAt: s.updatedAt)
    }

    private func rowToSubmission(_ row: SubmissionRow) -> Submission {
        Submission(id: row.id, hackathonId: row.hackathonId, teamId: row.teamId, title: row.title, description: row.description, githubRepoLink: row.githubRepoLink, demoLink: row.demoLink, submittedAt: row.submittedAt ?? Date(), updatedAt: row.updatedAt, status: Submission.SubmissionStatus(rawValue: row.status) ?? .draft)
    }

    // MARK: - Results

    func fetchResults() async throws -> [Result] {
        let rows: [ResultRow] = try await client.from("results").select().execute().value
        return rows.map { rowToResult($0) }
    }

    func fetchResults(forHackathon hackathonId: UUID) async throws -> [Result] {
        let rows: [ResultRow] = try await client
            .from("results")
            .select()
            .eq("hackathon_id", value: hackathonId.uuidString)
            .execute()
            .value
        return rows.map { rowToResult($0) }
    }

    func insertResult(_ r: Result) async throws {
        try await client.from("results").insert(resultToRow(r)).execute()
    }

    func insertResults(_ results: [Result]) async throws {
        guard !results.isEmpty else { return }
        let rows = results.map { resultToRow($0) }
        try await client.from("results").insert(rows).execute()
    }

    // MARK: - Hackathon Completion

    func markHackathonCompleted(_ hackathonId: UUID) async throws {
        struct Patch: Encodable { let isCompleted: Bool }
        try await client
            .from("hackathons")
            .update(["is_completed": true])
            .eq("id", value: hackathonId.uuidString)
            .execute()
    }

    private func resultToRow(_ r: Result) -> ResultRow {
        ResultRow(id: r.id, teamName: r.teamName, projectTitle: r.projectTitle, awardTitle: r.awardTitle, awardCategory: r.awardCategory, hackathonId: r.hackathonId, teamLogo: r.teamLogo, projectDescription: r.projectDescription, position: r.position, dateAwarded: r.dateAwarded)
    }

    private func rowToResult(_ row: ResultRow) -> Result {
        Result(id: row.id, teamName: row.teamName, projectTitle: row.projectTitle, awardTitle: row.awardTitle, awardCategory: row.awardCategory, hackathonId: row.hackathonId, teamLogo: row.teamLogo, projectDescription: row.projectDescription, position: row.position, dateAwarded: row.dateAwarded ?? Date())
    }

    // MARK: - Notifications

    func fetchNotifications() async throws -> [AppNotification] {
        let rows: [NotificationRow] = try await client.from("notifications").select().execute().value
        return rows.map { rowToNotification($0) }
    }

    func insertNotification(_ n: AppNotification, userId: UUID?) async throws {
        var row = notificationToRow(n)
        row = NotificationRow(id: n.id, userId: userId, username: n.username, title: n.title, message: n.message, type: n.type.rawValue, isRead: n.isRead, actionTitle: n.actionTitle, relatedId: n.relatedId, createdAt: n.createdAt)
        try await client.from("notifications").insert(row).execute()
    }

    func updateNotification(_ n: AppNotification) async throws {
        try await client.from("notifications").update(notificationToRow(n)).eq("id", value: n.id.uuidString).execute()
    }

    func deleteNotification(id: UUID) async throws {
        try await client.from("notifications").delete().eq("id", value: id.uuidString).execute()
    }

    private func notificationToRow(_ n: AppNotification) -> NotificationRow {
        NotificationRow(id: n.id, userId: nil, username: n.username, title: n.title, message: n.message, type: n.type.rawValue, isRead: n.isRead, actionTitle: n.actionTitle, relatedId: n.relatedId, createdAt: n.createdAt)
    }

    private func rowToNotification(_ row: NotificationRow) -> AppNotification {
        AppNotification(id: row.id, username: row.username, title: row.title, message: row.message, type: AppNotification.NotificationType(rawValue: row.type) ?? .system, isRead: row.isRead, actionTitle: row.actionTitle, relatedId: row.relatedId, createdAt: row.createdAt ?? Date())
    }

    // MARK: - Hackathon Announcements

    func fetchHackathonAnnouncements(hackathonId: UUID) async throws -> [HackathonAnnouncement] {
        let rows: [HackathonAnnouncementRow] = try await client.from("hackathon_announcements").select().eq("hackathon_id", value: hackathonId.uuidString).execute().value
        return rows.map { HackathonAnnouncement(id: $0.id, hackathonId: $0.hackathonId, authorName: $0.authorName, title: $0.title, message: $0.message, createdAt: $0.createdAt ?? Date()) }
    }

    func insertHackathonAnnouncement(_ a: HackathonAnnouncement) async throws {
        let row = HackathonAnnouncementRow(id: a.id, hackathonId: a.hackathonId, authorName: a.authorName, title: a.title, message: a.message, createdAt: a.createdAt)
        do {
            try await client.from("hackathon_announcements").insert(row).execute()
        } catch {
            // Backward-compatibility: older schemas may not yet have a "title" column.
            let legacyRow = LegacyHackathonAnnouncementInsertRow(
                id: a.id,
                hackathonId: a.hackathonId,
                authorName: a.authorName,
                message: a.message,
                createdAt: a.createdAt
            )
            try await client.from("hackathon_announcements").insert(legacyRow).execute()
        }
    }

    // MARK: - Attachments

    func fetchAttachments() async throws -> [Attachment] {
        let rows: [AttachmentRow] = try await client.from("attachments").select().execute().value
        return rows.map { Attachment(id: $0.id, url: $0.url, fileName: $0.fileName, fileType: $0.fileType, uploadedAt: $0.uploadedAt ?? Date()) }
    }

    func insertAttachment(_ a: Attachment) async throws {
        let row = AttachmentRow(id: a.id, url: a.url, fileName: a.fileName, fileType: a.fileType, uploadedAt: a.uploadedAt)
        try await client.from("attachments").insert(row).execute()
    }

}

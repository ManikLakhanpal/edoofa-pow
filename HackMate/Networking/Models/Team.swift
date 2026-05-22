//
//  Team.swift
//  HackMate
//
//  Created by Ketan Sharma on 10/11/25.
//

import Foundation
import UIKit

// MARK: - Team Status Enum

enum TeamStatus: String, Codable {
    case upcoming = "Upcoming"
    case ongoing = "Ongoing"
    case completed = "Completed"
    case cancelled = "Cancelled"
    
    var badgeColor: UIColor {
        switch self {
        case .upcoming:
            return UIColor(red: 0.55, green: 0.38, blue: 0.96, alpha: 1.0) // Purple #8C62F6
        case .ongoing:
            return UIColor(red: 0.33, green: 0.38, blue: 0.96, alpha: 1.0) // Blue #5562F6
        case .completed:
            return UIColor(red: 0.30, green: 0.69, blue: 0.31, alpha: 1.0) // Green
        case .cancelled:
            return UIColor(red: 0.96, green: 0.26, blue: 0.21, alpha: 1.0) // Red
        }
    }
    
    var displayText: String {
        return self.rawValue
    }
}

// MARK: - Team Model

struct Team: Codable, Identifiable, Equatable {
    let id: UUID
    var name: String
    var hackathonId: UUID? // Made optional - teams can exist without hackathons
    var leaderId: UUID
    var memberIds: [UUID]
    var createdAt: Date
    var updatedAt: Date?
    var description: String?
    var teamMembers: [TeamMember]?
    var teamIcon: String? // Icon/image identifier for the team

    init(
        name: String,
        hackathonId: UUID? = nil,
        leaderId: UUID,
        memberIds: [UUID] = [],
        description: String? = nil,
        teamMembers: [TeamMember]? = nil,
        teamIcon: String? = nil
    ) {
        self.id = UUID()
        self.name = name
        self.hackathonId = hackathonId
        self.leaderId = leaderId
        self.memberIds = memberIds
        self.createdAt = Date()
        self.updatedAt = nil
        self.description = description
        self.teamMembers = teamMembers
        self.teamIcon = teamIcon
    }

    /// Init for loading from Supabase (preserves id)
    init(id: UUID, name: String, hackathonId: UUID? = nil, leaderId: UUID, memberIds: [UUID] = [], description: String? = nil, teamMembers: [TeamMember]? = nil, teamIcon: String? = nil, createdAt: Date = Date(), updatedAt: Date? = nil) {
        self.id = id
        self.name = name
        self.hackathonId = hackathonId
        self.leaderId = leaderId
        self.memberIds = memberIds
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.description = description
        self.teamMembers = teamMembers
        self.teamIcon = teamIcon
    }

    static func == (lhs: Team, rhs: Team) -> Bool {
        return lhs.id == rhs.id
    }
}


// MARK: - Team Data Model
class TeamDataModel {

    static let shared = TeamDataModel()

    private var teams: [Team] = []
    private var registeredHackathonIds: Set<UUID> = []

    private init() {}

    // MARK: - Public Methods
    
    func seedRegisteredHackathonIds(_ hackathonIds: [UUID]) {
        self.registeredHackathonIds = Set(hackathonIds)
    }

    func getAllTeams() -> [Team] {
        return teams
    }

    func getTeam(by id: UUID) -> Team? {
        return teams.first(where: { $0.id == id })
    }

    func getTeams(forHackathon hackathonId: UUID) -> [Team] {
        return teams.filter { $0.hackathonId == hackathonId }
    }

    func getTeams(forLeader leaderId: UUID) -> [Team] {
        return teams.filter { $0.leaderId == leaderId }
    }
    
    /// Get teams that the current logged-in user is a member of
    func getTeamsForCurrentUser() -> [Team] {
        guard let currentUser = UserDataModel.shared.getCurrentUser() else {
            print("⚠️ No current user found")
            return []
        }
        
        return getTeams(forUser: currentUser.id)
    }
    
    /// Get teams for a specific user
    func getTeams(forUser userId: UUID) -> [Team] {
        // Check TeamMemberDataModel for memberships
        let userTeamMemberships = TeamMemberDataModel.shared.getTeams(forUser: userId)
        let userTeamIds = Set(userTeamMemberships.map { $0.teamId })
        
        // Filter teams where user is a member via TeamMemberDataModel
        var userTeams = teams.filter { userTeamIds.contains($0.id) }
        
        // Also check memberIds field directly (fallback for teams created/joined)
        let teamsFromMemberIds = teams.filter { $0.memberIds.contains(userId) || $0.leaderId == userId }
        
        // Combine both results and remove duplicates
        let allTeamIds = Set(userTeams.map { $0.id })
        for team in teamsFromMemberIds {
            if !allTeamIds.contains(team.id) {
                userTeams.append(team)
            }
        }
        
        return userTeams
    }
    
    /// Check if user is already in a team for a specific hackathon
    func isUserInTeamForHackathon(userId: UUID, hackathonId: UUID) -> Bool {
        let userTeams = getTeams(forUser: userId)
        return userTeams.contains { $0.hackathonId == hackathonId }
    }
    
    /// Convenience: check registration using current logged-in user
    func isCurrentUserRegistered(for hackathonId: UUID) -> Bool {
        if registeredHackathonIds.contains(hackathonId) {
            return true
        }
        guard let currentUser = UserDataModel.shared.getCurrentUser() else { return false }
        return isUserInTeamForHackathon(userId: currentUser.id, hackathonId: hackathonId)
    }
    
    /// Returns the team the current user is registered with for this hackathon, if any
    func currentUserTeam(for hackathonId: UUID) -> Team? {
        guard let currentUser = UserDataModel.shared.getCurrentUser() else { return nil }
        return getTeams(forUser: currentUser.id).first { $0.hackathonId == hackathonId }
    }
    
    /// Finds any hackathon for which the current user is already registered, whose dates
    /// overlap with the given hackathon. Returns (hackathonName, teamName) for the alert.
    func conflictingRegistration(
        for hackathon: Hackathon,
        allHackathons: [Hackathon]
    ) -> (hackathonName: String, teamName: String)? {
        guard let currentUser = UserDataModel.shared.getCurrentUser() else { return nil }
        let userTeams = getTeams(forUser: currentUser.id)
        
        for team in userTeams {
            guard let registeredHackathonId = team.hackathonId,
                  registeredHackathonId != hackathon.id,
                  let registeredHackathon = allHackathons.first(where: { $0.id == registeredHackathonId })
            else { continue }
            
            // Check date overlap: two intervals [s1,e1] and [s2,e2] overlap if s1 <= e2 && s2 <= e1
            let doesOverlap = hackathon.dates.start <= registeredHackathon.dates.end &&
                              registeredHackathon.dates.start <= hackathon.dates.end
            if doesOverlap {
                return (hackathonName: registeredHackathon.name, teamName: team.name)
            }
        }
        return nil
    }
    
    /// Get available teams to join for a hackathon (teams user is not part of)
    func getAvailableTeams(forHackathon hackathonId: UUID, excludingUser userId: UUID) -> [Team] {
        let userTeamMemberships = TeamMemberDataModel.shared.getTeams(forUser: userId)
        let userTeamIds = Set(userTeamMemberships.map { $0.teamId })
        
        return teams.filter { $0.hackathonId == hackathonId && !userTeamIds.contains($0.id) }
    }

    // MARK: - CREATE


    func addTeam(_ team: Team) {
        if let existingIndex = teams.firstIndex(where: { $0.id == team.id }) {
            teams[existingIndex] = team
        } else {
            teams.append(team)
        }
    }

    /// Add team to Supabase and cache (async)
    func addTeamInSupabase(_ team: Team) async throws {
        try await SupabaseDataService.shared.insertTeam(team)
        addTeam(team)
    }

    /// Fetch all teams for current user from Supabase and cache locally
    func fetchTeamsFromSupabase() async throws {
        guard let currentUser = UserDataModel.shared.getCurrentUser() else {
            print("⚠️ Cannot fetch user teams: No current user")
            teams = []
            return
        }
        teams = try await SupabaseDataService.shared.fetchUserTeams(userId: currentUser.id)
        
        let hackathonIds = teams.compactMap { $0.hackathonId }
        seedRegisteredHackathonIds(hackathonIds)
    }

    func createTeam(name: String,
                    hackathonId: UUID? = nil,
                    leaderId: UUID,
                    memberIds: [UUID] = [],
                    description: String? = nil,
                    teamMembers: [TeamMember]? = nil,
                    teamIcon: String? = nil) -> Team {

        let newTeam = Team(
            name: name,
            hackathonId: hackathonId,
            leaderId: leaderId,
            memberIds: memberIds,
            description: description,
            teamMembers: teamMembers,
            teamIcon: teamIcon
        )

        teams.append(newTeam)
        return newTeam
    }

    // MARK: - UPDATE

    func updateTeam(_ team: Team) {
        if let index = teams.firstIndex(where: { $0.id == team.id }) {
            teams[index] = team
            teams[index].updatedAt = Date()
        }
    }

    /// Persist team update to Supabase (async)
    func updateTeamInSupabase(_ team: Team) async throws {
        try await SupabaseDataService.shared.updateTeam(team)
        updateTeam(team)
    }

    func updateTeam(id: UUID,
                    newName: String? = nil,
                    newMemberIds: [UUID]? = nil,
                    newLeaderId: UUID? = nil) -> Bool {

        guard let index = teams.firstIndex(where: { $0.id == id }) else {
            return false
        }

        if let newName = newName { teams[index].name = newName }
        if let newMemberIds = newMemberIds { teams[index].memberIds = newMemberIds }
        if let newLeaderId = newLeaderId { teams[index].leaderId = newLeaderId }

        teams[index].updatedAt = Date()

        return true
    }

    // MARK: - DELETE

    func deleteTeam(by id: UUID) -> Bool {
        guard let index = teams.firstIndex(where: { $0.id == id }) else {
            return false
        }
        teams.remove(at: index)
        return true
    }

    func deleteTeams(forHackathon hackathonId: UUID) {
        teams.removeAll { $0.hackathonId == hackathonId }
    }

    /// Delete team from Supabase (async)
    func deleteTeamInSupabase(by id: UUID) async throws -> Bool {
        try await SupabaseDataService.shared.deleteTeam(id: id)
        return deleteTeam(by: id)
    }

    // MARK: - UTILITIES

    func clearAll() {
        teams.removeAll()
    }

    /// Force reload from Supabase (used after data reset)
    func forceReloadFromSampleData() async {
        do {
            teams = try await SupabaseDataService.shared.fetchTeams()
            print("🔄 TeamDataModel force reloaded \(teams.count) teams")
        } catch {
            print("❌ TeamDataModel fetch failed: \(error)")
        }
    }
}

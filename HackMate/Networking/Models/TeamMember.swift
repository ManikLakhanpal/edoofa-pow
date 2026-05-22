//
//  TeamMember.swift
//  HackMate
//
//  Created by Ketan Sharma on 10/11/25.
//

import Foundation

// MARK: - TeamMember Model
struct TeamMember: Codable, Identifiable, Equatable {
    let id: UUID
    var teamId: UUID
    var userId: UUID
    var role: TeamRole
    var joinedAt: Date

    enum TeamRole: String, Codable {
        case leader = "Leader"
        case member = "Member"
    }

    // MARK: - Initializer
    init(
        teamId: UUID,
        userId: UUID,
        role: TeamRole,
        joinedAt: Date = Date()
    ) {
        self.id = UUID()
        self.teamId = teamId
        self.userId = userId
        self.role = role
        self.joinedAt = joinedAt
    }

    /// Init for loading from Supabase (preserves id)
    init(id: UUID, teamId: UUID, userId: UUID, role: TeamRole, joinedAt: Date) {
        self.id = id
        self.teamId = teamId
        self.userId = userId
        self.role = role
        self.joinedAt = joinedAt
    }

    static func == (lhs: TeamMember, rhs: TeamMember) -> Bool {
        return lhs.id == rhs.id
    }
}


// MARK: - TeamMember Data Model
class TeamMemberDataModel {

    static let shared = TeamMemberDataModel()

    private var teamMembers: [TeamMember] = []

    private init() {}

    // MARK: - Public Methods

    func getAllTeamMembers() -> [TeamMember] {
        return teamMembers
    }

    func getTeamMember(by id: UUID) -> TeamMember? {
        return teamMembers.first(where: { $0.id == id })
    }

    func getMembers(forTeam teamId: UUID) -> [TeamMember] {
        return teamMembers.filter { $0.teamId == teamId }
    }

    func getTeams(forUser userId: UUID) -> [TeamMember] {
        return teamMembers.filter { $0.userId == userId }
    }

    // MARK: - CREATE

    func addTeamMember(_ teamMember: TeamMember) {
        teamMembers.append(teamMember)
    }

    /// Fetch all team members from Supabase into cache
    func fetchTeamMembersFromSupabase() async throws {
        teamMembers = try await SupabaseDataService.shared.fetchTeamMembers()
    }

    func createTeamMember(
        teamId: UUID,
        userId: UUID,
        role: TeamMember.TeamRole
    ) -> TeamMember {
        let newMember = TeamMember(
            teamId: teamId,
            userId: userId,
            role: role
        )
        teamMembers.append(newMember)
        return newMember
    }

    // MARK: - UPDATE

    func updateTeamMember(_ teamMember: TeamMember) {
        if let index = teamMembers.firstIndex(where: { $0.id == teamMember.id }) {
            teamMembers[index] = teamMember
        }
    }

    func updateTeamMember(
        id: UUID,
        newRole: TeamMember.TeamRole? = nil
    ) -> Bool {
        guard let index = teamMembers.firstIndex(where: { $0.id == id }) else {
            return false
        }
        if let newRole = newRole { teamMembers[index].role = newRole }
        return true
    }

    // MARK: - DELETE

    func deleteTeamMember(by id: UUID) -> Bool {
        guard let index = teamMembers.firstIndex(where: { $0.id == id }) else {
            return false
        }
        teamMembers.remove(at: index)
        return true
    }

    func deleteMembers(forTeam teamId: UUID) {
        teamMembers.removeAll { $0.teamId == teamId }
    }

    func deleteMembers(forUser userId: UUID) {
        teamMembers.removeAll { $0.userId == userId }
    }

    // MARK: - UTILITIES

    func clearAll() {
        teamMembers.removeAll()
    }

    /// Force reload from Supabase (used after data reset)
    func forceReloadFromSampleData() async {
        do {
            teamMembers = try await SupabaseDataService.shared.fetchTeamMembers()
            print("🔄 TeamMemberDataModel force reloaded \(teamMembers.count) team members")
        } catch {
            print("❌ TeamMemberDataModel fetch failed: \(error)")
        }
    }
}

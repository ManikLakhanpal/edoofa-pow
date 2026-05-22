//
//  TeamJoinRequest.swift
//  HackMate
//
//  Created by Aniket Singla on 24/11/25.
//

import Foundation

// MARK: - TeamJoinRequest Model
struct TeamJoinRequest: Codable, Identifiable, Equatable {
    let id: UUID
    var teamId: UUID
    var userId: UUID
    var status: RequestStatus
    var requestedAt: Date
    var respondedAt: Date?
    
    enum RequestStatus: String, Codable {
        case pending = "Pending"
        case accepted = "Accepted"
        case rejected = "Rejected"
    }
    
    // MARK: - Initializer
    init(
        teamId: UUID,
        userId: UUID,
        status: RequestStatus = .pending,
        requestedAt: Date = Date(),
        respondedAt: Date? = nil
    ) {
        self.id = UUID()
        self.teamId = teamId
        self.userId = userId
        self.status = status
        self.requestedAt = requestedAt
        self.respondedAt = respondedAt
    }

    /// Init for loading from Supabase (preserves id)
    init(id: UUID, teamId: UUID, userId: UUID, status: RequestStatus = .pending, requestedAt: Date = Date(), respondedAt: Date? = nil) {
        self.id = id
        self.teamId = teamId
        self.userId = userId
        self.status = status
        self.requestedAt = requestedAt
        self.respondedAt = respondedAt
    }
    
    static func == (lhs: TeamJoinRequest, rhs: TeamJoinRequest) -> Bool {
        return lhs.id == rhs.id
    }
}

// MARK: - TeamJoinRequest Data Model
class TeamJoinRequestDataModel {
    
    static let shared = TeamJoinRequestDataModel()
    
    private var joinRequests: [TeamJoinRequest] = []
    
    private init() {}
    
    // MARK: - Public Methods
    
    func getAllJoinRequests() -> [TeamJoinRequest] {
        return joinRequests
    }
    
    func getJoinRequest(by id: UUID) -> TeamJoinRequest? {
        return joinRequests.first(where: { $0.id == id })
    }
    
    func getRequests(forTeam teamId: UUID) -> [TeamJoinRequest] {
        return joinRequests.filter { $0.teamId == teamId }
    }
    
    func getPendingRequests(forTeam teamId: UUID) -> [TeamJoinRequest] {
        return joinRequests.filter { $0.teamId == teamId && $0.status == .pending }
    }
    
    func getRequests(forUser userId: UUID) -> [TeamJoinRequest] {
        return joinRequests.filter { $0.userId == userId }
    }
    
    // MARK: - CREATE
    
    func addJoinRequest(_ request: TeamJoinRequest) {
        joinRequests.append(request)
    }

    /// Fetch all team join requests from Supabase into cache
    func fetchTeamJoinRequestsFromSupabase() async throws {
        joinRequests = try await SupabaseDataService.shared.fetchTeamJoinRequests()
    }

    func createJoinRequest(
        teamId: UUID,
        userId: UUID
    ) -> TeamJoinRequest {
        let newRequest = TeamJoinRequest(
            teamId: teamId,
            userId: userId
        )
        joinRequests.append(newRequest)
        return newRequest
    }

    // MARK: - UPDATE

    func updateJoinRequest(_ request: TeamJoinRequest) {
        if let index = joinRequests.firstIndex(where: { $0.id == request.id }) {
            joinRequests[index] = request
        }
    }

    func acceptRequest(id: UUID) -> Bool {
        guard let index = joinRequests.firstIndex(where: { $0.id == id }) else {
            return false
        }
        joinRequests[index].status = .accepted
        joinRequests[index].respondedAt = Date()
        return true
    }

    func rejectRequest(id: UUID) -> Bool {
        guard let index = joinRequests.firstIndex(where: { $0.id == id }) else {
            return false
        }
        joinRequests[index].status = .rejected
        joinRequests[index].respondedAt = Date()
        return true
    }

    // MARK: - DELETE

    func deleteJoinRequest(by id: UUID) -> Bool {
        guard let index = joinRequests.firstIndex(where: { $0.id == id }) else {
            return false
        }
        joinRequests.remove(at: index)
        return true
    }

    func deleteRequests(forTeam teamId: UUID) {
        joinRequests.removeAll { $0.teamId == teamId }
    }

    func deleteRequests(forUser userId: UUID) {
        joinRequests.removeAll { $0.userId == userId }
    }

    // MARK: - UTILITIES

    func clearAll() {
        joinRequests.removeAll()
    }

    /// Force reload from Supabase (used after data reset)
    func forceReloadFromSampleData() async {
        do {
            joinRequests = try await SupabaseDataService.shared.fetchTeamJoinRequests()
            print("🔄 TeamJoinRequestDataModel force reloaded \(joinRequests.count) join requests")
        } catch {
            print("❌ TeamJoinRequestDataModel fetch failed: \(error)")
        }
    }
}

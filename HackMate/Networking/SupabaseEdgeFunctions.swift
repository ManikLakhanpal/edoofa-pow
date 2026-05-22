//
//  SupabaseEdgeFunctions.swift
//  HackMate
//
//  Invokes Supabase Edge Functions for hackathon fetch and registration.
//

import Foundation
import Supabase

// MARK: - API Responses

private struct FetchHackathonResponse: Decodable {
    let hackathon: HackathonRow
}

private struct FetchHackathonBody: Encodable {
    let hackathonId: String
}

// MARK: - Register for Hackathon

struct RegisterForHackathonCreatePayload {
    let name: String
    let description: String?
    let hackathonId: UUID
    let teamIcon: String?
}

struct RegisterForHackathonLinkPayload {
    let teamId: UUID
    let hackathonId: UUID
}

// MARK: - Register Response (team returned from edge function uses snake_case)

private struct RegisterTeamResponse: Decodable {
    let id: String
    let name: String
    let hackathonId: String?
    let leaderId: String
    let memberIds: [String]
    let description: String?
    let teamIcon: String?
    let createdAt: String
    let updatedAt: String?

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

private struct RegisterForHackathonResponse: Decodable {
    let team: RegisterTeamResponse
    let success: Bool
}

// MARK: - SupabaseEdgeFunctions

enum SupabaseEdgeFunctions {

    private static var client: SupabaseClient { SupabaseManager.shared.client }

    // Fetch Hackathons and My Teams have been migrated to use SupabaseDataService (Client-side)

    /// Fetches one hackathon via the fetch-hackathon edge function.
    static func invokeFetchHackathon(id: UUID) async throws -> Hackathon {
        let session = try await client.auth.session
        let token = session.accessToken
        let body = FetchHackathonBody(hackathonId: id.uuidString)
        let options = FunctionInvokeOptions(
            headers: ["Authorization": "Bearer \(token)"],
            body: body
        )
        let response: FetchHackathonResponse = try await client.functions.invoke("fetch-hackathon", options: options)
        return SupabaseDataService.hackathon(from: response.hackathon)
    }

    /// Registers for a hackathon via the register-for-hackathon edge function.
    /// - Parameters:
    ///   - createPayload: Use when creating a new team (action: "create")
    ///   - linkPayload: Use when linking an existing team (action: "link")
    static func invokeRegisterForHackathon(
        createPayload: RegisterForHackathonCreatePayload? = nil,
        linkPayload: RegisterForHackathonLinkPayload? = nil
    ) async throws -> Team {
        let session = try await client.auth.session
        let token = session.accessToken

        let options: FunctionInvokeOptions
        if let create = createPayload {
            let body = RegisterCreateBody(
                action: "create",
                team: RegisterTeamPayload(
                    name: create.name,
                    description: create.description,
                    hackathonId: create.hackathonId.uuidString,
                    teamIcon: create.teamIcon
                )
            )
            options = FunctionInvokeOptions(
                headers: ["Authorization": "Bearer \(token)"],
                body: body
            )
        } else if let link = linkPayload {
            let body = RegisterLinkBody(
                action: "link",
                teamId: link.teamId.uuidString,
                hackathonId: link.hackathonId.uuidString
            )
            options = FunctionInvokeOptions(
                headers: ["Authorization": "Bearer \(token)"],
                body: body
            )
        } else {
            throw NSError(domain: "SupabaseEdgeFunctions", code: -1, userInfo: [NSLocalizedDescriptionKey: "Either createPayload or linkPayload must be provided"])
        }

        let response: RegisterForHackathonResponse = try await client.functions.invoke("register-for-hackathon", options: options)
        return teamFromResponse(response.team)
    }

    private static func teamFromResponse(_ r: RegisterTeamResponse) -> Team {
        let memberIds = r.memberIds.compactMap { UUID(uuidString: $0) }
        let createdAt = ISO8601DateFormatter().date(from: r.createdAt) ?? Date()
        let updatedAt = r.updatedAt.flatMap { ISO8601DateFormatter().date(from: $0) }
        return Team(
            id: UUID(uuidString: r.id) ?? UUID(),
            name: r.name,
            hackathonId: r.hackathonId.flatMap { UUID(uuidString: $0) },
            leaderId: UUID(uuidString: r.leaderId) ?? UUID(),
            memberIds: memberIds,
            description: r.description,
            teamMembers: nil,
            teamIcon: r.teamIcon,
            createdAt: createdAt,
            updatedAt: updatedAt
        )
    }
}

// MARK: - Request Body Structs

private struct RegisterTeamPayload: Encodable {
    let name: String
    let description: String?
    let hackathonId: String
    let teamIcon: String?
}

private struct RegisterCreateBody: Encodable {
    let action: String
    let team: RegisterTeamPayload
}

private struct RegisterLinkBody: Encodable {
    let action: String
    let teamId: String
    let hackathonId: String
}


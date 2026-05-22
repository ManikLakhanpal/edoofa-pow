//
//  SupabaseManager.swift
//  HackMate
//
//  Created by Manik Lakhanpal on 09/11/25.
//

import Foundation
import Supabase
import Auth

// MARK: - AppUserInfo
/// Plain Swift struct — no Supabase types leak outside SupabaseManager.
struct AppUserInfo {
    let email: String
    let role: String?
    let fullName: String
    let username: String
    let organizationName: String
}

// MARK: - SupabaseManager
class SupabaseManager {

    static let shared = SupabaseManager()

    let client: SupabaseClient

    private init() {
        client = SupabaseClient(
            supabaseURL: URL(string: "https://hhdgcmhznncpkozuaoss.supabase.co")!,
            supabaseKey: "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImhoZGdjbWh6bm5jcGtvenVhb3NzIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzE5MDY3ODgsImV4cCI6MjA4NzQ4Mjc4OH0.etnUJRxU16qV2aJVhiMWiICqFB_gk1mhm0UrbbAW0rw"
        )
    }

    // MARK: - Session helpers

    /// Returns true if there is a valid cached session.
    func isLoggedIn() async -> Bool {
        do {
            _ = try await client.auth.session
            return true
        } catch {
            return false
        }
    }

    /// Current auth user's UUID (auth.uid())
    func currentAuthUserId() async -> UUID? {
        guard let session = try? await client.auth.session else { return nil }
        return session.user.id
    }

    /// Role stored in user metadata, e.g. "participant" or "organizer".
    func currentUserRole() async -> String? {
        guard let session = try? await client.auth.session else { return nil }
        if case .string(let role) = session.user.userMetadata["role"] { return role }
        return nil
    }

    /// Get string from user metadata (for sync)
    func metadataString(for key: String) async -> String? {
        guard let session = try? await client.auth.session else { return nil }
        if case .string(let v) = session.user.userMetadata[key] { return v }
        return nil
    }

    /// Get string array from user metadata (for sync)
    func metadataStringArray(for key: String) async -> [String]? {
        guard let session = try? await client.auth.session else { return nil }
        if case .array(let arr) = session.user.userMetadata[key] {
            return arr.compactMap { if case .string(let s) = $0 { return s }; return nil }
        }
        return nil
    }

    /// Lightweight user info for display, using only plain Swift types.
    func currentUserInfo() async -> AppUserInfo? {
        guard let session = try? await client.auth.session else { return nil }
        let user = session.user
        var fullName = ""
        var username = ""
        var orgName  = ""
        var role: String? = nil
        if case .string(let v) = user.userMetadata["full_name"]        { fullName = v }
        if case .string(let v) = user.userMetadata["username"]         { username = v }
        if case .string(let v) = user.userMetadata["organization_name"]{ orgName  = v }
        if case .string(let v) = user.userMetadata["role"]             { role     = v }
        return AppUserInfo(
            email: user.email ?? "",
            role: role,
            fullName: fullName,
            username: username,
            organizationName: orgName
        )
    }

    // MARK: - Email / Password Auth

    /// Signs in and returns the user's role string ("participant" / "organizer" / nil).
    func signIn(email: String, password: String) async throws -> String? {
        let session = try await client.auth.signIn(email: email, password: password)
        if case .string(let role) = session.user.userMetadata["role"] { return role }
        return nil
    }

    /// Registers a new user. Returns the registered email.
    func signUp(email: String, password: String) async throws -> String? {
        let response = try await client.auth.signUp(email: email, password: password)
        return response.user.email
    }

    /// Signs the current user out.
    func signOut() async throws {
        try await client.auth.signOut()
    }

    /// Permanently delete the current user's auth account. Requires the delete-account Edge Function
    /// to be deployed. Deploy with: `npx supabase functions deploy delete-account --project-ref <PROJECT_REF> --no-verify-jwt`
    func deleteAccount() async throws {
        let session = try await client.auth.session
        let token = session.accessToken
        let options = FunctionInvokeOptions(headers: ["Authorization": "Bearer \(token)"])
        _ = try await client.functions.invoke("delete-account", options: options)
    }

    /// Update password for current user (Supabase Auth)
    func updatePassword(newPassword: String) async throws {
        _ = try await client.auth.update(user: UserAttributes(password: newPassword))
    }

    // MARK: - Password Reset

    /// Sends a password reset email
    func resetPasswordForEmail(email: String) async throws {
        try await client.auth.resetPasswordForEmail(
            email,
            redirectTo: URL(string: "hackmate.w16manik.ninja://forgot-password")
        )
    }

    // MARK: - Sign in with Apple
    
    /// Signs in with an Apple identity token. Returns the user's role (nil if unset).
    /// Optional `nonce` is included for additional security when available.
    func signInWithApple(idToken: String, nonce: String? = nil) async throws -> String? {
        let credentials = OpenIDConnectCredentials(
            provider: .apple,
            idToken: idToken,
            nonce: nonce
        )
        let session = try await client.auth.signInWithIdToken(credentials: credentials)
        if case .string(let role) = session.user.userMetadata["role"] { return role }
        return nil
    }

    // MARK: - Calendar State Storage

    /// Gets the list of hackathon IDs the user has already added to their calendar across devices
    func getAddedToCalendarEventIds() async -> [String] {
        return await metadataStringArray(for: "added_to_calendar_events") ?? []
    }

    /// Appends the hackathon ID to the user's metadata array of added calendar events
    func markEventAsAddedToCalendar(eventId: UUID) async throws {
        var existingIds = await getAddedToCalendarEventIds()
        let eventIdString = eventId.uuidString
        
        // Prevent duplicates
        guard !existingIds.contains(eventIdString) else { return }
        
        existingIds.append(eventIdString)
        
        let metadata: [String: AnyJSON] = [
            "added_to_calendar_events": .array(existingIds.map { .string($0) })
        ]
        
        _ = try await client.auth.update(user: UserAttributes(data: metadata))
    }

    // MARK: - Profile Setup

    /// Saves participant profile data as Supabase user metadata.
    func saveParticipantProfile(
        fullName: String,
        username: String,
        bio: String?,
        skills: [String],
        github: String?,
        linkedin: String?,
        twitter: String?
    ) async throws {
        var metadata: [String: AnyJSON] = [
            "role":      .string("participant"),
            "full_name": .string(fullName),
            "username":  .string(username),
            "skills":    .array(skills.map { .string($0) })
        ]
        if let v = bio,      !v.isEmpty { metadata["bio"]      = .string(v) }
        if let v = github,   !v.isEmpty { metadata["github"]   = .string(v) }
        if let v = linkedin, !v.isEmpty { metadata["linkedin"] = .string(v) }
        if let v = twitter,  !v.isEmpty { metadata["twitter"]  = .string(v) }

        _ = try await client.auth.update(user: UserAttributes(data: metadata))
    }

    /// Saves organizer profile data as Supabase user metadata.
    func saveOrganizerProfile(
        organizationName: String,
        contactEmail: String,
        description: String?,
        website: String?,
        github: String?,
        linkedin: String?,
        twitter: String?
    ) async throws {
        let normalizedOrgName = organizationName.trimmingCharacters(in: .whitespacesAndNewlines)
        let normalizedContactEmail = contactEmail.trimmingCharacters(in: .whitespacesAndNewlines)
        let normalizedDescription = description?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let normalizedWebsite = website?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let normalizedGithub = github?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let normalizedLinkedin = linkedin?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let normalizedTwitter = twitter?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

        var metadata: [String: AnyJSON] = [
            "role":              .string("organizer"),
            "organization_name": .string(normalizedOrgName),
            "contact_email":     .string(normalizedContactEmail),
            // Always write optional profile keys so cleared fields do not keep stale metadata.
            "description":       .string(normalizedDescription),
            "website":           .string(normalizedWebsite),
            "github":            .string(normalizedGithub),
            "linkedin":          .string(normalizedLinkedin),
            "twitter":           .string(normalizedTwitter)
        ]

        _ = try await client.auth.update(user: UserAttributes(data: metadata))
    }
}

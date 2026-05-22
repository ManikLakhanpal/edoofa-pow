//
//  User.swift
//  HackMate
//
//  Created by Manik Lakhanpal on 09/11/25.
//

import Foundation

// MARK: - User Struct
struct User: Equatable, Codable, Identifiable {
    let id: UUID
    var fullName: String
    var username: String
    var password: String
    var email: String
    var bio: String?
    var skills: [String]?
    var github: String?
    var linkedIn: String?
    var twitter: String?
    var website: String?
    
    init(
        fullName: String,
        username: String,
        password: String,
        email: String,
        bio: String? = nil,
        skills: [String] = [],
        github: String? = nil,
        linkedIn: String? = nil,
        twitter: String? = nil,
        website: String? = nil
    ) {
        self.id = UUID()
        self.fullName = fullName
        self.username = username
        self.password = password
        self.email = email
        self.bio = bio
        self.skills = skills
        self.github = github
        self.linkedIn = linkedIn
        self.twitter = twitter
        self.website = website
    }

    /// Init for loading from Supabase (preserves id)
    init(id: UUID, fullName: String, username: String, email: String, bio: String? = nil, skills: [String] = [], github: String? = nil, linkedIn: String? = nil, twitter: String? = nil, website: String? = nil) {
        self.id = id
        self.fullName = fullName
        self.username = username
        self.password = ""
        self.email = email
        self.bio = bio
        self.skills = skills
        self.github = github
        self.linkedIn = linkedIn
        self.twitter = twitter
        self.website = website
    }

    static func == (lhs: User, rhs: User) -> Bool {
        return lhs.id == rhs.id
    }
}


// MARK: - User Data Model
class UserDataModel {

    static let shared = UserDataModel()

    private var users: [User] = []
    private(set) var currentUserId: UUID?

    private init() {
        _ = loadCurrentUserId()
    }

    // MARK: - Public Methods

    func getAllUsers() -> [User] {
        return users
    }
    
    func setCurrentUser(userId: UUID) {
        currentUserId = userId
        UserDefaults.standard.set(userId.uuidString, forKey: "currentUserId")
    }

    /// Set current user from Supabase sync (adds to cache)
    func setCurrentUser(_ user: User) {
        currentUserId = user.id
        UserDefaults.standard.set(user.id.uuidString, forKey: "currentUserId")
        if let idx = users.firstIndex(where: { $0.id == user.id }) {
            users[idx] = user
        } else {
            users.append(user)
        }
    }
    
    func getCurrentUser() -> User? {
        if let userId = currentUserId ?? loadCurrentUserId() {
            return users.first(where: { $0.id == userId })
        }
        return nil
    }
    
    private func loadCurrentUserId() -> UUID? {
        guard let uuidString = UserDefaults.standard.string(forKey: "currentUserId"),
              let uuid = UUID(uuidString: uuidString) else {
            return nil
        }
        currentUserId = uuid
        return uuid
    }
    
    func logout() {
        currentUserId = nil
        UserDefaults.standard.removeObject(forKey: "currentUserId")
    }
    
    // MARK: - Authentication
    
    /// Authenticates a user with email and password
    /// - Parameters:
    ///   - email: User's email address
    ///   - password: User's password
    /// - Returns: User object if authentication successful, nil otherwise
    func authenticate(email: String, password: String) -> User? {
        guard let user = users.first(where: { $0.email == email }) else {
            return nil // User not found
        }
        
        guard user.password == password else {
            return nil // Wrong password
        }
        
        // Authentication successful
        setCurrentUser(userId: user.id)
        return user
    }
    
    /// Checks if a user exists with the given email
    /// - Parameter email: Email address to check
    /// - Returns: true if user exists, false otherwise
    func userExists(email: String) -> Bool {
        return users.contains(where: { $0.email == email })
    }
    
    /// Checks if a user exists with the given username
    /// - Parameter username: Username to check
    /// - Returns: true if user exists, false otherwise
    func userExists(username: String) -> Bool {
        return users.contains(where: { $0.username == username })
    }
    
    /// Validates email format
    /// - Parameter email: Email address to validate
    /// - Returns: true if email format is valid, false otherwise
    func isValidEmail(_ email: String) -> Bool {
        let emailRegex = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,64}"
        let emailPredicate = NSPredicate(format: "SELF MATCHES %@", emailRegex)
        return emailPredicate.evaluate(with: email)
    }

    func addUser(_ user: User) {
        users.append(user)
    }

    func updateUser(_ user: User) {
        if let index = users.firstIndex(where: { $0.id == user.id }) {
            users[index] = user
        }
    }

    /// Persist user to Supabase (async)
    func updateUserInSupabase(_ user: User) async throws {
        try await SupabaseDataService.shared.updateUser(user)
        updateUser(user)
    }

    /// Fetch all users from Supabase into cache
    func fetchUsersFromSupabase() async throws {
        users = try await SupabaseDataService.shared.fetchUsers()
    }

    func deleteUser(at index: Int) {
        users.remove(at: index)
    }
    
    /// Force reload from Supabase (used after data reset)
    func forceReloadFromSampleData() async {
        do {
            users = try await SupabaseDataService.shared.fetchUsers()
            currentUserId = nil
            print("🔄 UserDataModel force reloaded \(users.count) users")
        } catch {
            print("❌ UserDataModel fetch failed: \(error)")
        }
    }
}

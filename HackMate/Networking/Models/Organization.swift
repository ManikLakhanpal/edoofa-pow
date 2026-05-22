//
//  Organization.swift
//  HackMate
//
//  Created by Ankit Bansal on 10/11/25.
//

import Foundation

// MARK: - Organization Struct
struct Organization: Equatable, Codable, Identifiable {
    let id: UUID
    var organizationName: String
    var description: String?
    var website: String?
    var password: String
    var email: String
    var contactEmail: String
    var officeEmail: String?
    var github: String?
    var linkedIn: String?
    var twitter: String?
    var logo: String?
    var verified: Bool

    init(
        organizationName: String,
        email: String,
        password: String,
        contactEmail: String,
        description: String? = nil,
        website: String? = nil,
        officeEmail: String? = nil,
        github: String? = nil,
        linkedIn: String? = nil,
        twitter: String? = nil,
        logo: String? = nil,
        verified: Bool = false
    ) {
        self.id = UUID()
        self.organizationName = organizationName
        self.email = email
        self.password = password
        self.description = description
        self.website = website
        self.contactEmail = contactEmail
        self.officeEmail = officeEmail
        self.github = github
        self.linkedIn = linkedIn
        self.twitter = twitter
        self.logo = logo
        self.verified = verified
    }

    /// Init for loading from Supabase (preserves id)
    init(id: UUID, organizationName: String, email: String, contactEmail: String, description: String? = nil, website: String? = nil, officeEmail: String? = nil, github: String? = nil, linkedIn: String? = nil, twitter: String? = nil, logo: String? = nil, verified: Bool = false) {
        self.id = id
        self.organizationName = organizationName
        self.email = email
        self.password = ""
        self.description = description
        self.website = website
        self.contactEmail = contactEmail
        self.officeEmail = officeEmail
        self.github = github
        self.linkedIn = linkedIn
        self.twitter = twitter
        self.logo = logo
        self.verified = verified
    }

    static func == (lhs: Organization, rhs: Organization) -> Bool {
        lhs.id == rhs.id
    }
}

// MARK: - Organization Data Model
class OrganizationDataModel {

    static let shared = OrganizationDataModel()

    private var organizations: [Organization] = []
    private(set) var currentOrganizationId: UUID?

    private init() {
        _ = loadCurrentOrganizationId()
    }

    // MARK: - Public Methods

    func getAllOrganizations() -> [Organization] {
        return organizations
    }

    func addOrganization(_ organization: Organization) {
        organizations.append(organization)
    }

    func updateOrganization(_ organization: Organization) {
        if let index = organizations.firstIndex(where: { $0.id == organization.id }) {
            organizations[index] = organization
        }
    }

    /// Persist organization to Supabase (async)
    func updateOrganizationInSupabase(_ org: Organization) async throws {
        try await SupabaseDataService.shared.updateOrganization(org)
        updateOrganization(org)
    }

    /// Fetch all organizations from Supabase into cache
    func fetchOrganizationsFromSupabase() async throws {
        organizations = try await SupabaseDataService.shared.fetchOrganizations()
    }

    func deleteOrganization(at index: Int) {
        organizations.remove(at: index)
    }
    
    // MARK: - Current Organization Management
    
    func setCurrentOrganization(organizationId: UUID) {
        currentOrganizationId = organizationId
        UserDefaults.standard.set(organizationId.uuidString, forKey: "currentOrganizationId")
    }

    /// Set current organization from Supabase sync (adds to cache)
    func setCurrentOrganization(_ org: Organization) {
        currentOrganizationId = org.id
        UserDefaults.standard.set(org.id.uuidString, forKey: "currentOrganizationId")
        if let idx = organizations.firstIndex(where: { $0.id == org.id }) {
            organizations[idx] = org
        } else {
            organizations.append(org)
        }
    }
    
    func getCurrentOrganization() -> Organization? {
        if let orgId = currentOrganizationId ?? loadCurrentOrganizationId() {
            return organizations.first(where: { $0.id == orgId })
        }
        return nil
    }
    
    private func loadCurrentOrganizationId() -> UUID? {
        guard let uuidString = UserDefaults.standard.string(forKey: "currentOrganizationId"),
              let uuid = UUID(uuidString: uuidString) else {
            return nil
        }
        currentOrganizationId = uuid
        return uuid
    }
    
    func logout() {
        currentOrganizationId = nil
        UserDefaults.standard.removeObject(forKey: "currentOrganizationId")
    }
    
    // MARK: - Authentication
    
    /// Authenticates an organization with email and password
    /// - Parameters:
    ///   - email: Organization's email address
    ///   - password: Organization's password
    /// - Returns: Organization object if authentication successful, nil otherwise
    func authenticate(email: String, password: String) -> Organization? {
        guard let organization = organizations.first(where: { $0.email == email }) else {
            return nil // Organization not found
        }
        
        guard organization.password == password else {
            return nil // Wrong password
        }
        
        // Authentication successful
        setCurrentOrganization(organizationId: organization.id)
        return organization
    }
    
    /// Checks if an organization exists with the given email
    /// - Parameter email: Email address to check
    /// - Returns: true if organization exists, false otherwise
    func organizationExists(email: String) -> Bool {
        return organizations.contains(where: { $0.email == email })
    }
    
    /// Validates email format
    /// - Parameter email: Email address to validate
    /// - Returns: true if email format is valid, false otherwise
    func isValidEmail(_ email: String) -> Bool {
        let emailRegex = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,64}"
        let emailPredicate = NSPredicate(format: "SELF MATCHES %@", emailRegex)
        return emailPredicate.evaluate(with: email)
    }

}

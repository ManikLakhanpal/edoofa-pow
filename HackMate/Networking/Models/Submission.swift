//
//  Submission.swift
//  HackMate
//
//  Created by Ketan Sharma on 10/11/25.
//

import Foundation

// MARK: - Submission Struct
struct Submission: Equatable, Codable, Identifiable {
    let id: UUID
    var hackathonId: UUID
    var teamId: UUID
    var title: String
    var description: String
    var githubRepoLink: String?
    var demoLink: String?
    var submittedAt: Date
    var updatedAt: Date?
    var status: SubmissionStatus

    enum SubmissionStatus: String, Codable {
        case draft = "Draft"
        case submitted = "Submitted"
        case underReview = "Under Review"
        case reviewed = "Reviewed"
    }

    init(
        hackathonId: UUID,
        teamId: UUID,
        title: String,
        description: String,
        githubRepoLink: String? = nil,
        demoLink: String? = nil,
        submittedAt: Date = Date(),
        updatedAt: Date? = nil,
        status: SubmissionStatus = .draft
    ) {
        self.id = UUID()
        self.hackathonId = hackathonId
        self.teamId = teamId
        self.title = title
        self.description = description
        self.githubRepoLink = githubRepoLink
        self.demoLink = demoLink
        self.submittedAt = submittedAt
        self.updatedAt = updatedAt
        self.status = status
    }

    /// Init for loading from Supabase (preserves id)
    init(id: UUID, hackathonId: UUID, teamId: UUID, title: String, description: String, githubRepoLink: String? = nil, demoLink: String? = nil, submittedAt: Date = Date(), updatedAt: Date? = nil, status: SubmissionStatus = .draft) {
        self.id = id
        self.hackathonId = hackathonId
        self.teamId = teamId
        self.title = title
        self.description = description
        self.githubRepoLink = githubRepoLink
        self.demoLink = demoLink
        self.submittedAt = submittedAt
        self.updatedAt = updatedAt
        self.status = status
    }

    static func == (lhs: Submission, rhs: Submission) -> Bool {
        return lhs.id == rhs.id
    }
}


// MARK: - Submission Data Model
final class SubmissionDataModel {

    static let shared = SubmissionDataModel()

    private let documentsDirectory =
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!

    private let archiveURL: URL

    private var submissions: [Submission] = []

    private init() {
        archiveURL = documentsDirectory
            .appendingPathComponent("submissions")
            .appendingPathExtension("json")
        loadSubmissions()
    }

    // MARK: - Public Methods

    func getAllSubmissions() -> [Submission] {
        return submissions
    }

    func getSubmission(by id: UUID) -> Submission? {
        return submissions.first(where: { $0.id == id })
    }

    func getSubmissions(forTeam teamId: UUID) -> [Submission] {
        return submissions.filter { $0.teamId == teamId }
    }

    func getSubmissions(forHackathon hackathonId: UUID) -> [Submission] {
        return submissions.filter { $0.hackathonId == hackathonId }
    }

    // MARK: - CREATE

    func addSubmission(_ submission: Submission) {
        submissions.append(submission)
        saveSubmissions()
    }

    @discardableResult
    func createSubmission(hackathonId: UUID,
                          teamId: UUID,
                          title: String,
                          description: String,
                          githubRepoLink: String? = nil,
                          demoLink: String? = nil,
                          status: Submission.SubmissionStatus = .draft) -> Submission {

        let newSubmission = Submission(
            hackathonId: hackathonId,
            teamId: teamId,
            title: title,
            description: description,
            githubRepoLink: githubRepoLink,
            demoLink: demoLink,
            status: status
        )

        submissions.append(newSubmission)
        saveSubmissions()
        return newSubmission
    }

    // MARK: - UPDATE

    func updateSubmission(_ submission: Submission) {
        if let index = submissions.firstIndex(where: { $0.id == submission.id }) {
            submissions[index] = submission
            submissions[index].updatedAt = Date()
            saveSubmissions()
        }
    }

    func updateSubmission(id: UUID,
                          newTitle: String? = nil,
                          newDescription: String? = nil,
                          newGithubRepoLink: String? = nil,
                          newDemoLink: String? = nil,
                          newStatus: Submission.SubmissionStatus? = nil) -> Bool {

        guard let index = submissions.firstIndex(where: { $0.id == id }) else {
            return false
        }

        if let newTitle = newTitle { submissions[index].title = newTitle }
        if let newDescription = newDescription { submissions[index].description = newDescription }
        if let newGithubRepoLink = newGithubRepoLink { submissions[index].githubRepoLink = newGithubRepoLink }
        if let newDemoLink = newDemoLink { submissions[index].demoLink = newDemoLink }
        if let newStatus = newStatus { submissions[index].status = newStatus }

        submissions[index].updatedAt = Date()
        saveSubmissions()
        return true
    }


    // MARK: - DELETE

    func deleteSubmission(at index: Int) {
        guard submissions.indices.contains(index) else { return }
        submissions.remove(at: index)
        saveSubmissions()
    }

    func deleteSubmission(by id: UUID) -> Bool {
        guard let index = submissions.firstIndex(where: { $0.id == id }) else { return false }
        submissions.remove(at: index)
        saveSubmissions()
        return true
    }

    func deleteSubmissions(forTeam teamId: UUID) {
        submissions.removeAll { $0.teamId == teamId }
        saveSubmissions()
    }

    func deleteSubmissions(forHackathon hackathonId: UUID) {
        submissions.removeAll { $0.hackathonId == hackathonId }
        saveSubmissions()
    }


    // MARK: - Utilities

    func clearAll() {
        submissions.removeAll()
        saveSubmissions()
    }


    // MARK: - Persistence

    private func loadSubmissions() {
        if let saved = loadSubmissionsFromDisk() {
            submissions = saved
        } else {
            submissions = loadSampleSubmissions()
        }
    }

    private func loadSubmissionsFromDisk() -> [Submission]? {
        guard let codedData = try? Data(contentsOf: archiveURL) else { return nil }
        let decoder = JSONDecoder()
        return try? decoder.decode([Submission].self, from: codedData)
    }

    private func saveSubmissions() {
        let encoder = JSONEncoder()
        let codedData = try? encoder.encode(submissions)
        try? codedData?.write(to: archiveURL, options: .noFileProtection)
    }

    private func loadSampleSubmissions() -> [Submission] {
        guard let url = Bundle.main.url(forResource: "sampleSubmissions", withExtension: "json") else {
            return []
        }
        do {
            let jsonData = try Data(contentsOf: url)
            let decoder = JSONDecoder()
            return try decoder.decode([Submission].self, from: jsonData)
        } catch {
            print("Error loading sample submissions: \(error)")
            return []
        }
    }
}

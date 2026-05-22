//
//  Result.swift
//  HackMate
//
//  Created by Ketan Sharma on 10/11/25.
//

import Foundation

// MARK: - Result Struct
struct Result: Equatable, Codable, Identifiable {
    let id: UUID
    var teamName: String
    var projectTitle: String
    var awardTitle: String                // e.g., "Top Place", "Runner-up", "Special Mention"
    var awardCategory: String?            // e.g., "Most Innovative", "Social Award"
    var hackathonId: UUID?                // To link with specific hackathon
    var teamLogo: String?                 // URL or local asset name for logo
    var projectDescription: String?       // Optional short project summary
    var position: Int?                    // e.g., 1 = Winner, 2 = Runner-up, etc.
    var dateAwarded: Date

    init(
        teamName: String,
        projectTitle: String,
        awardTitle: String,
        awardCategory: String? = nil,
        hackathonId: UUID? = nil,
        teamLogo: String? = nil,
        projectDescription: String? = nil,
        position: Int? = nil,
        dateAwarded: Date = Date()
    ) {
        self.id = UUID()
        self.teamName = teamName
        self.projectTitle = projectTitle
        self.awardTitle = awardTitle
        self.awardCategory = awardCategory
        self.hackathonId = hackathonId
        self.teamLogo = teamLogo
        self.projectDescription = projectDescription
        self.position = position
        self.dateAwarded = dateAwarded
    }

    /// Init for loading from Supabase (preserves id)
    init(id: UUID, teamName: String, projectTitle: String, awardTitle: String, awardCategory: String? = nil, hackathonId: UUID? = nil, teamLogo: String? = nil, projectDescription: String? = nil, position: Int? = nil, dateAwarded: Date = Date()) {
        self.id = id
        self.teamName = teamName
        self.projectTitle = projectTitle
        self.awardTitle = awardTitle
        self.awardCategory = awardCategory
        self.hackathonId = hackathonId
        self.teamLogo = teamLogo
        self.projectDescription = projectDescription
        self.position = position
        self.dateAwarded = dateAwarded
    }

    static func == (lhs: Result, rhs: Result) -> Bool {
        return lhs.id == rhs.id
    }
}


// MARK: - Result Data Model
final class ResultDataModel {

    static let shared = ResultDataModel()

    private let documentsDirectory =
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!

    private let archiveURL: URL

    private var results: [Result] = []

    private init() {
        archiveURL = documentsDirectory
            .appendingPathComponent("results")
            .appendingPathExtension("json")
        loadResults()
    }

    // MARK: - Public Methods

    func getAllResults() -> [Result] {
        return results
    }

    func getResult(by id: UUID) -> Result? {
        return results.first(where: { $0.id == id })
    }

    func getResults(forHackathon hackathonId: UUID) -> [Result] {
        return results.filter { $0.hackathonId == hackathonId }
    }

    func getResults(forTeamName teamName: String) -> [Result] {
        return results.filter { $0.teamName.lowercased() == teamName.lowercased() }
    }

    // MARK: - CREATE

    /// Adds an existing Result and persists
    func addResult(_ result: Result) {
        results.append(result)
        saveResults()
    }

    /// Convenience creator
    @discardableResult
    func createResult(teamName: String,
                      projectTitle: String,
                      awardTitle: String,
                      awardCategory: String? = nil,
                      hackathonId: UUID? = nil,
                      teamLogo: String? = nil,
                      projectDescription: String? = nil,
                      position: Int? = nil) -> Result {
        let newResult = Result(
            teamName: teamName,
            projectTitle: projectTitle,
            awardTitle: awardTitle,
            awardCategory: awardCategory,
            hackathonId: hackathonId,
            teamLogo: teamLogo,
            projectDescription: projectDescription,
            position: position
        )
        results.append(newResult)
        saveResults()
        return newResult
    }

    // MARK: - UPDATE

    func updateResult(_ result: Result) {
        if let index = results.firstIndex(where: { $0.id == result.id }) {
            results[index] = result
            results[index].dateAwarded = Date()
            saveResults()
        }
    }

    func updateResult(id: UUID,
                      awardTitle: String? = nil,
                      awardCategory: String? = nil,
                      position: Int? = nil) -> Bool {
        guard let index = results.firstIndex(where: { $0.id == id }) else {
            return false
        }

        if let awardTitle = awardTitle { results[index].awardTitle = awardTitle }
        if let awardCategory = awardCategory { results[index].awardCategory = awardCategory }
        if let position = position { results[index].position = position }
        results[index].dateAwarded = Date()
        saveResults()
        return true
    }

    // MARK: - DELETE

    func deleteResult(at index: Int) {
        guard results.indices.contains(index) else { return }
        results.remove(at: index)
        saveResults()
    }

    func deleteResult(by id: UUID) -> Bool {
        guard let index = results.firstIndex(where: { $0.id == id }) else {
            return false
        }
        results.remove(at: index)
        saveResults()
        return true
    }

    func deleteResults(forHackathon hackathonId: UUID) {
        results.removeAll { $0.hackathonId == hackathonId }
        saveResults()
    }

    // MARK: - Utilities

    func clearAll() {
        results.removeAll()
        saveResults()
    }

    // MARK: - Persistence

    private func loadResults() {
        if let saved = loadResultsFromDisk() {
            results = saved
        } else {
            results = loadSampleResults()
        }
    }

    private func loadResultsFromDisk() -> [Result]? {
        guard let codedData = try? Data(contentsOf: archiveURL) else { return nil }
        let decoder = JSONDecoder()
        return try? decoder.decode([Result].self, from: codedData)
    }

    private func saveResults() {
        let encoder = JSONEncoder()
        let codedData = try? encoder.encode(results)
        try? codedData?.write(to: archiveURL, options: .noFileProtection)
    }

    private func loadSampleResults() -> [Result] {
        guard let url = Bundle.main.url(forResource: "sampleResults", withExtension: "json") else {
            return []
        }
        do {
            let jsonData = try Data(contentsOf: url)
            let decoder = JSONDecoder()
            return try decoder.decode([Result].self, from: jsonData)
        } catch {
            print("Error loading sample results: \(error)")
            return []
        }
    }
}

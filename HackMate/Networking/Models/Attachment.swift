//
//  Attachment.swift
//  HackMate
//
//  Created by Aniket Singla on 09/11/25.
//

import Foundation

// MARK: - Attachment Model
struct Attachment: Codable, Identifiable, Equatable {
    let id: UUID
    var url: String
    var fileName: String?
    var fileType: String?
    var uploadedAt: Date

    // MARK: - Initializer
    init(
        url: String,
        fileName: String? = nil,
        fileType: String? = nil
    ) {
        self.id = UUID()
        self.url = url
        self.fileName = fileName
        self.fileType = fileType
        self.uploadedAt = Date()
    }

    /// Init for loading from Supabase (preserves id)
    init(id: UUID, url: String, fileName: String? = nil, fileType: String? = nil, uploadedAt: Date = Date()) {
        self.id = id
        self.url = url
        self.fileName = fileName
        self.fileType = fileType
        self.uploadedAt = uploadedAt
    }

    static func == (lhs: Attachment, rhs: Attachment) -> Bool {
        return lhs.id == rhs.id
    }
}


// MARK: - Attachment Data Model
class AttachmentDataModel {

    static let shared = AttachmentDataModel()

    private let documentsDirectory =
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!

    private let archiveURL: URL

    private var attachments: [Attachment] = []

    private init() {
        archiveURL = documentsDirectory
            .appendingPathComponent("attachments")
            .appendingPathExtension("json")
        loadAttachments()
    }

    // MARK: - Public Methods

    func getAllAttachments() -> [Attachment] {
        return attachments
    }

    func getAttachment(by id: UUID) -> Attachment? {
        return attachments.first(where: { $0.id == id })
    }

    func getAttachments(byFileType fileType: String) -> [Attachment] {
        return attachments.filter { $0.fileType == fileType }
    }

    // MARK: - CREATE

    func addAttachment(_ attachment: Attachment) {
        attachments.append(attachment)
        saveAttachments()
    }

    func createAttachment(
        url: String,
        fileName: String? = nil,
        fileType: String? = nil
    ) -> Attachment {
        let newAttachment = Attachment(
            url: url,
            fileName: fileName,
            fileType: fileType
        )
        attachments.append(newAttachment)
        saveAttachments()
        return newAttachment
    }

    // MARK: - UPDATE

    func updateAttachment(_ attachment: Attachment) {
        if let index = attachments.firstIndex(where: { $0.id == attachment.id }) {
            attachments[index] = attachment
            saveAttachments()
        }
    }

    func updateAttachment(
        id: UUID,
        newURL: String? = nil,
        newFileName: String? = nil,
        newFileType: String? = nil
    ) -> Bool {
        guard let index = attachments.firstIndex(where: { $0.id == id }) else {
            return false
        }

        if let newURL = newURL { attachments[index].url = newURL }
        if let newFileName = newFileName { attachments[index].fileName = newFileName }
        if let newFileType = newFileType { attachments[index].fileType = newFileType }

        saveAttachments()
        return true
    }

    // MARK: - DELETE

    func deleteAttachment(by id: UUID) -> Bool {
        guard let index = attachments.firstIndex(where: { $0.id == id }) else {
            return false
        }
        attachments.remove(at: index)
        saveAttachments()
        return true
    }

    // MARK: - UTILITIES

    func clearAll() {
        attachments.removeAll()
        saveAttachments()
    }

    // MARK: - Persistence

    private func loadAttachments() {
        if let saved = loadAttachmentsFromDisk() {
            attachments = saved
        } else {
            attachments = loadSampleAttachments()
        }
    }

    private func loadAttachmentsFromDisk() -> [Attachment]? {
        guard let codedData = try? Data(contentsOf: archiveURL) else { return nil }
        let decoder = JSONDecoder()
        return try? decoder.decode([Attachment].self, from: codedData)
    }

    private func saveAttachments() {
        let encoder = JSONEncoder()
        guard let codedData = try? encoder.encode(attachments) else { return }
        try? codedData.write(to: archiveURL, options: .noFileProtection)
    }

    private func loadSampleAttachments() -> [Attachment] {
        guard let url = Bundle.main.url(forResource: "sampleAttachments", withExtension: "json") else {
            return []
        }
        do {
            let jsonData = try Data(contentsOf: url)
            let decoder = JSONDecoder()
            return try decoder.decode([Attachment].self, from: jsonData)
        } catch {
            print("Error loading sample attachments: \(error)")
            return []
        }
    }
}

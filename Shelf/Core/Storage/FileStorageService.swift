import Foundation
import UniformTypeIdentifiers
import PDFKit
import AppKit

final class FileStorageService {
    static let shared = FileStorageService()

    let rootURL: URL
    let attachmentsURL: URL
    let previewsURL: URL

    private init() {
        let fm = FileManager.default
        let base = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        rootURL = base.appendingPathComponent("Shelf", isDirectory: true)
        attachmentsURL = rootURL.appendingPathComponent("Attachments", isDirectory: true)
        previewsURL = rootURL.appendingPathComponent("Previews", isDirectory: true)
        for url in [rootURL, attachmentsURL, previewsURL] {
            try? fm.createDirectory(at: url, withIntermediateDirectories: true)
        }
    }

    func url(forPreviewFilename filename: String) -> URL {
        previewsURL.appendingPathComponent(filename)
    }

    func url(forAttachmentFilename filename: String) -> URL {
        attachmentsURL.appendingPathComponent(filename)
    }

    struct StoredFile {
        let filename: String
        let originalName: String
        let size: Int64
        let mimeType: String?
        let utType: UTType?
        let pageCount: Int?
        let originalPath: String
    }

    /// Copy a file into attachments storage, return stored metadata.
    func storeAttachment(from sourceURL: URL) throws -> StoredFile {
        let fm = FileManager.default
        let accessed = sourceURL.startAccessingSecurityScopedResource()
        defer { if accessed { sourceURL.stopAccessingSecurityScopedResource() } }

        let originalName = sourceURL.lastPathComponent
        let safeName = originalName.isEmpty ? "file" : originalName
        let filename = UUID().uuidString + "_" + safeName
        let dest = attachmentsURL.appendingPathComponent(filename)
        if fm.fileExists(atPath: dest.path) { try fm.removeItem(at: dest) }
        try fm.copyItem(at: sourceURL, to: dest)

        let attrs = try fm.attributesOfItem(atPath: dest.path)
        let size = (attrs[.size] as? NSNumber)?.int64Value ?? 0
        let utType = UTType(filenameExtension: sourceURL.pathExtension)
        let mimeType = utType?.preferredMIMEType
        let pageCount = pdfPageCount(for: dest, utType: utType)
        return StoredFile(filename: filename, originalName: safeName, size: size, mimeType: mimeType, utType: utType, pageCount: pageCount, originalPath: sourceURL.path)
    }

    func pdfPageCount(for url: URL, utType: UTType?) -> Int? {
        guard utType?.conforms(to: .pdf) == true else { return nil }
        guard let doc = PDFDocument(url: url) else { return nil }
        return doc.pageCount
    }

    func fileExists(at url: URL) -> Bool {
        FileManager.default.fileExists(atPath: url.path)
    }

    func storeData(_ data: Data, filename: String, in directory: URL) throws -> String {
        let dest = directory.appendingPathComponent(filename)
        try data.write(to: dest, options: .atomic)
        return filename
    }

    func storePreviewData(_ data: Data, suggestedExtension: String = "jpg") throws -> String {
        let filename = UUID().uuidString + "." + suggestedExtension
        return try storeData(data, filename: filename, in: previewsURL)
    }

    func deleteFile(named filename: String, in directory: URL) {
        let url = directory.appendingPathComponent(filename)
        try? FileManager.default.removeItem(at: url)
    }
}

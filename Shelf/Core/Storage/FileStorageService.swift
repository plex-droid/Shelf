import Foundation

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

    /// Copy a file into attachments storage, return stored filename.
    func storeAttachment(from sourceURL: URL) throws -> (filename: String, size: Int64) {
        let fm = FileManager.default
        let filename = UUID().uuidString + "_" + sourceURL.lastPathComponent
        let dest = attachmentsURL.appendingPathComponent(filename)
        if fm.fileExists(atPath: dest.path) { try fm.removeItem(at: dest) }
        try fm.copyItem(at: sourceURL, to: dest)
        let attrs = try fm.attributesOfItem(atPath: dest.path)
        let size = (attrs[.size] as? NSNumber)?.int64Value ?? 0
        return (filename, size)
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

import Foundation
import SwiftData

@Model
final class Attachment {
    var id: UUID = UUID()
    var filename: String = ""
    var originalName: String? = nil
    var mimeType: String? = nil
    var fileSize: Int64 = 0
    var dateAdded: Date = Date.now
    var item: Item? = nil

    init(filename: String, originalName: String? = nil, mimeType: String? = nil, fileSize: Int64 = 0) {
        self.id = UUID()
        self.filename = filename
        self.originalName = originalName
        self.mimeType = mimeType
        self.fileSize = fileSize
        self.dateAdded = .now
    }
}

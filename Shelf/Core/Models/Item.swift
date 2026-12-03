import Foundation
import SwiftData

@Model
final class Item {
    var id: UUID = UUID()
    var title: String = ""
    var typeRaw: String = ItemType.link.rawValue
    var sourceURL: String? = nil
    var itemDescription: String? = nil
    var note: String? = nil
    var previewImageFilename: String? = nil
    var dateAdded: Date = Date.now
    var dateModified: Date = Date.now
    var isFavorite: Bool = false
    var isDeleted: Bool = false
    var domain: String? = nil
    var mimeType: String? = nil
    var fileSize: Int64? = nil
    var pageCount: Int? = nil
    var originalFilePath: String? = nil

    // type-specific
    var quoteText: String? = nil
    var quoteAuthor: String? = nil
    var placeName: String? = nil
    var latitude: Double? = nil
    var longitude: Double? = nil

    @Relationship(deleteRule: .cascade, inverse: \Attachment.item)
    var attachments: [Attachment] = []

    @Relationship(deleteRule: .nullify)
    var tags: [Tag] = []

    @Relationship(deleteRule: .nullify)
    var shelves: [LibraryShelf] = []

    var type: ItemType {
        get { ItemType(rawValue: typeRaw) ?? .other }
        set { typeRaw = newValue.rawValue }
    }

    init(title: String, type: ItemType = .link) {
        self.id = UUID()
        self.title = title
        self.typeRaw = type.rawValue
        self.dateAdded = .now
        self.dateModified = .now
    }
}

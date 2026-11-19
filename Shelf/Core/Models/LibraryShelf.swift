import Foundation
import SwiftData

@Model
final class LibraryShelf {
    var id: UUID = UUID()
    var name: String = ""
    var icon: String = "books.vertical"
    var colorHex: String = "#007AFF"
    var shelfDescription: String? = nil
    var dateCreated: Date = Date.now
    var dateModified: Date = Date.now
    var sortOrder: Int = 0

    @Relationship(deleteRule: .nullify, inverse: \Item.shelves)
    var items: [Item] = []

    @Relationship(deleteRule: .nullify)
    var tags: [Tag] = []

    init(name: String, icon: String = "books.vertical", colorHex: String = "#007AFF", shelfDescription: String? = nil) {
        self.id = UUID()
        self.name = name
        self.icon = icon
        self.colorHex = colorHex
        self.shelfDescription = shelfDescription
        self.dateCreated = .now
        self.dateModified = .now
    }
}

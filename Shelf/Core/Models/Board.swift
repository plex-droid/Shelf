import Foundation
import SwiftData

@Model
final class Board {
    var id: UUID = UUID()
    var name: String = ""
    var dateCreated: Date = Date.now
    var dateModified: Date = Date.now

    @Relationship(deleteRule: .cascade, inverse: \BoardElement.board)
    var elements: [BoardElement] = []

    init(name: String) {
        self.id = UUID()
        self.name = name
        self.dateCreated = .now
        self.dateModified = .now
    }
}

@Model
final class BoardElement {
    var id: UUID = UUID()
    var itemID: UUID = UUID()
    var positionX: Double = 0
    var positionY: Double = 0
    var width: Double = 220
    var height: Double = 100
    var board: Board? = nil

    init(itemID: UUID, x: Double = 0, y: Double = 0) {
        self.id = UUID()
        self.itemID = itemID
        self.positionX = x
        self.positionY = y
    }
}

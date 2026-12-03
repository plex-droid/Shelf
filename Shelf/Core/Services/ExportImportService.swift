import Foundation
import SwiftData
import AppKit
import UniformTypeIdentifiers

struct ExportedAttachment: Codable {
    var filename: String
    var originalName: String?
    var fileSize: Int64
    var relativePath: String
}

struct ExportedShelf: Codable {
    var name: String
    var icon: String
    var colorHex: String
    var shelfDescription: String?
}

struct ExportedTag: Codable {
    var name: String
    var colorHex: String?
}

struct ExportedBoardElement: Codable {
    var itemID: UUID
    var positionX: Double
    var positionY: Double
    var width: Double
    var height: Double
}

struct ExportedBoard: Codable {
    var name: String
    var elements: [ExportedBoardElement]
}

struct ExportedItem: Codable {
    var id: UUID?
    var title: String
    var type: String
    var sourceURL: String?
    var itemDescription: String?
    var note: String?
    var quoteText: String?
    var quoteAuthor: String?
    var placeName: String?
    var isFavorite: Bool
    var isDeleted: Bool
    var dateAdded: Date
    var tags: [String]
    var shelves: [String]
    var previewImageFilename: String?
    var previewRelativePath: String?
    var attachments: [ExportedAttachment]
}

struct ExportedLibrary: Codable {
    var version: Int = 2
    var exportedAt: Date = .now
    var items: [ExportedItem]
    var shelves: [ExportedShelf]
    var tags: [ExportedTag]
    var boards: [ExportedBoard]
}

enum ExportImportService {
    static func export(context: ModelContext) {
        let items = (try? context.fetch(FetchDescriptor<Item>())) ?? []
        let shelves = (try? context.fetch(FetchDescriptor<LibraryShelf>())) ?? []
        let tags = (try? context.fetch(FetchDescriptor<Tag>())) ?? []
        let boards = (try? context.fetch(FetchDescriptor<Board>())) ?? []

        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.canCreateDirectories = true
        panel.prompt = "Export Here"
        panel.message = "Choose a folder to export the library into."
        guard panel.runModal() == .OK, let baseDir = panel.url else { return }

        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd_HH-mm-ss"
        let exportDir = baseDir.appendingPathComponent("ShelfExport_\(formatter.string(from: .now))", isDirectory: true)
        let filesDir = exportDir.appendingPathComponent("Files", isDirectory: true)
        try? FileManager.default.createDirectory(at: exportDir, withIntermediateDirectories: true)
        try? FileManager.default.createDirectory(at: filesDir, withIntermediateDirectories: true)

        let shelfNameById = Dictionary(uniqueKeysWithValues: shelves.map { ($0.id, $0.name) })
        let tagNameById = Dictionary(uniqueKeysWithValues: tags.map { ($0.id, $0.name) })

        var exportedItems: [ExportedItem] = []
        for item in items {
            var previewRel: String? = nil
            if let pf = item.previewImageFilename {
                let src = FileStorageService.shared.url(forPreviewFilename: pf)
                if FileManager.default.fileExists(atPath: src.path) {
                    let destName = "preview_\(pf)"
                    let dest = filesDir.appendingPathComponent(destName)
                    try? FileManager.default.copyItem(at: src, to: dest)
                    previewRel = "Files/\(destName)"
                }
            }
            var exportedAtts: [ExportedAttachment] = []
            for att in item.attachments {
                let src = FileStorageService.shared.url(forAttachmentFilename: att.filename)
                if FileManager.default.fileExists(atPath: src.path) {
                    let destName = "att_\(att.filename)"
                    let dest = filesDir.appendingPathComponent(destName)
                    try? FileManager.default.copyItem(at: src, to: dest)
                    exportedAtts.append(ExportedAttachment(filename: att.filename, originalName: att.originalName, fileSize: att.fileSize, relativePath: "Files/\(destName)"))
                }
            }
            exportedItems.append(ExportedItem(
                id: item.id,
                title: item.title,
                type: item.type.rawValue,
                sourceURL: item.sourceURL,
                itemDescription: item.itemDescription,
                note: item.note,
                quoteText: item.quoteText,
                quoteAuthor: item.quoteAuthor,
                placeName: item.placeName,
                isFavorite: item.isFavorite,
                isDeleted: item.isDeleted,
                dateAdded: item.dateAdded,
                tags: item.tags.compactMap { tagNameById[$0.id] },
                shelves: item.shelves.compactMap { shelfNameById[$0.id] },
                previewImageFilename: item.previewImageFilename,
                previewRelativePath: previewRel,
                attachments: exportedAtts
            ))
        }

        let exportedShelves = shelves.map { ExportedShelf(name: $0.name, icon: $0.icon, colorHex: $0.colorHex, shelfDescription: $0.shelfDescription) }
        let exportedTags = tags.map { ExportedTag(name: $0.name, colorHex: $0.colorHex) }
        let exportedBoards = boards.map { board in
            ExportedBoard(name: board.name, elements: board.elements.map { ExportedBoardElement(itemID: $0.itemID, positionX: $0.positionX, positionY: $0.positionY, width: $0.width, height: $0.height) })
        }

        let library = ExportedLibrary(items: exportedItems, shelves: exportedShelves, tags: exportedTags, boards: exportedBoards)

        do {
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            encoder.outputFormatting = .prettyPrinted
            let data = try encoder.encode(library)
            try data.write(to: exportDir.appendingPathComponent("manifest.json"))
        } catch {
            print("Export failed: \(error)")
        }
    }

    static func importLibrary(context: ModelContext) {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.prompt = "Import"
        panel.message = "Choose an exported Shelf folder."
        guard panel.runModal() == .OK, let dir = panel.url else { return }

        let manifestURL = dir.appendingPathComponent("manifest.json")
        guard FileManager.default.fileExists(atPath: manifestURL.path) else {
            print("No manifest.json found")
            return
        }

        do {
            let data = try Data(contentsOf: manifestURL)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            let library = try decoder.decode(ExportedLibrary.self, from: data)

            // Validate referenced files exist
            for item in library.items {
                if let rel = item.previewRelativePath {
                    guard FileManager.default.fileExists(atPath: dir.appendingPathComponent(rel).path) else {
                        print("Missing preview file: \(rel)")
                        return
                    }
                }
                for att in item.attachments {
                    guard FileManager.default.fileExists(atPath: dir.appendingPathComponent(att.relativePath).path) else {
                        print("Missing attachment file: \(att.relativePath)")
                        return
                    }
                }
            }

            // Import
            var shelfByName: [String: LibraryShelf] = [:]
            for es in library.shelves {
                let shelf = LibraryShelf(name: es.name, icon: es.icon, colorHex: es.colorHex, shelfDescription: es.shelfDescription)
                context.insert(shelf)
                shelfByName[es.name] = shelf
            }
            var tagByName: [String: Tag] = [:]
            for et in library.tags {
                let tag = Tag(name: et.name, colorHex: et.colorHex)
                context.insert(tag)
                tagByName[et.name] = tag
            }
            // Map original item UUIDs to newly created items so boards can reference them.
            var itemIDMap: [UUID: Item] = [:]
            for ei in library.items {
                let type = ItemType(rawValue: ei.type) ?? .other
                let item = Item(title: ei.title, type: type)
                item.sourceURL = ei.sourceURL
                item.itemDescription = ei.itemDescription
                item.note = ei.note
                item.quoteText = ei.quoteText
                item.quoteAuthor = ei.quoteAuthor
                item.placeName = ei.placeName
                item.isFavorite = ei.isFavorite
                item.isDeleted = ei.isDeleted
                item.dateAdded = ei.dateAdded
                item.dateModified = .now
                item.previewImageFilename = ei.previewImageFilename
                // copy preview file
                if let rel = ei.previewRelativePath, let pf = ei.previewImageFilename {
                    let src = dir.appendingPathComponent(rel)
                    if let storedName = try? FileStorageService.shared.storeData(try Data(contentsOf: src), filename: pf, in: FileStorageService.shared.previewsURL) {
                        item.previewImageFilename = storedName
                    }
                }
                // attachments
                for ea in ei.attachments {
                    let src = dir.appendingPathComponent(ea.relativePath)
                    let data = try Data(contentsOf: src)
                    let storedName = try FileStorageService.shared.storeData(data, filename: ea.filename, in: FileStorageService.shared.attachmentsURL)
                    let att = Attachment(filename: storedName, originalName: ea.originalName, fileSize: ea.fileSize)
                    att.item = item
                    item.attachments.append(att)
                    context.insert(att)
                }
                for tname in ei.tags {
                    if let tag = tagByName[tname] {
                        item.tags.append(tag)
                    } else {
                        let newTag = Tag(name: tname)
                        context.insert(newTag)
                        tagByName[tname] = newTag
                        item.tags.append(newTag)
                    }
                }
                for sname in ei.shelves {
                    if let shelf = shelfByName[sname] {
                        item.shelves.append(shelf)
                    }
                }
                context.insert(item)
                if let eiID = ei.id {
                    itemIDMap[eiID] = item
                }
            }
            // boards — remap element itemIDs to the newly imported items.
            for eb in library.boards {
                let board = Board(name: eb.name)
                context.insert(board)
                for ee in eb.elements {
                    if let item = itemIDMap[ee.itemID] {
                        let el = BoardElement(itemID: item.id, x: ee.positionX, y: ee.positionY)
                        el.width = ee.width
                        el.height = ee.height
                        el.board = board
                        board.elements.append(el)
                        context.insert(el)
                    }
                }
            }
            try context.save()
        } catch {
            print("Import failed: \(error)")
        }
    }
}

import Foundation
import SwiftUI
import SwiftData

enum ViewMode: String, CaseIterable, Identifiable {
    case grid
    case list
    case gallery
    var id: String { rawValue }
    var symbol: String {
        switch self {
        case .grid: return "square.grid.2x2"
        case .list: return "list.bullet"
        case .gallery: return "photo.on.rectangle"
        }
    }
}

enum TypeFilter: String, CaseIterable, Identifiable {
    case all
    case links
    case images
    case documents
    case notes
    case videos
    case others
    var id: String { rawValue }
    var label: String {
        switch self {
        case .all: return "All"
        case .links: return "Links"
        case .images: return "Images"
        case .documents: return "Documents"
        case .notes: return "Notes"
        case .videos: return "Videos"
        case .others: return "Others"
        }
    }
    func matches(_ item: Item) -> Bool {
        switch self {
        case .all: return true
        case .links: return item.type == .link || item.type == .article
        case .images: return item.type == .image
        case .documents: return item.type == .pdf || item.type == .document || item.type == .file
        case .notes: return item.type == .note || item.type == .quote
        case .videos: return item.type == .video || item.type == .music
        case .others: return item.type == .book || item.type == .place || item.type == .idea || item.type == .other
        }
    }
}

enum SortOption: String, CaseIterable, Identifiable {
    case dateNewest
    case dateOldest
    case modifiedNewest
    case nameAsc
    case nameDesc
    case typeAsc
    var id: String { rawValue }
    var label: String {
        switch self {
        case .dateNewest: return "Date Added (Newest)"
        case .dateOldest: return "Date Added (Oldest)"
        case .modifiedNewest: return "Date Modified"
        case .nameAsc: return "Name (A-Z)"
        case .nameDesc: return "Name (Z-A)"
        case .typeAsc: return "Type"
        }
    }
}

@Observable
final class LibraryViewModel {
    var selection: SidebarSelection = .library
    var viewMode: ViewMode = .grid
    var sortOption: SortOption = .dateNewest
    var typeFilter: TypeFilter = .all
    var searchText: String = ""
    var selectedItem: Item? = nil
    var selectedItems: Set<Item> = []
    var showInspector: Bool = false
    var showAddSheet: Bool = false
    var showNewShelfSheet: Bool = false
    var addType: ItemType? = nil

    func filteredItems(from all: [Item], shelves: [LibraryShelf], tags: [Tag]) -> [Item] {
        var items = all
        switch selection {
        case .library:
            items = items.filter { !$0.isDeleted }
        case .recentlyAdded:
            items = items.filter { !$0.isDeleted }
        case .favorites:
            items = items.filter { !$0.isDeleted && $0.isFavorite }
        case .shelf(let id):
            items = items.filter { !$0.isDeleted && $0.shelves.contains(where: { $0.id == id }) }
        case .tag(let id):
            items = items.filter { !$0.isDeleted && $0.tags.contains(where: { $0.id == id }) }
        case .trash:
            items = items.filter { $0.isDeleted }
        case .board, .settings, .smartShelf:
            items = []
        }
        // type filter
        if selection != .trash {
            items = items.filter { typeFilter.matches($0) }
        }
        // search
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if !q.isEmpty {
            items = items.filter { item in
                if item.title.lowercased().contains(q) { return true }
                if let d = item.itemDescription, d.lowercased().contains(q) { return true }
                if let n = item.note, n.lowercased().contains(q) { return true }
                if item.tags.contains(where: { $0.name.lowercased().contains(q) }) { return true }
                if item.shelves.contains(where: { $0.name.lowercased().contains(q) }) { return true }
                if let url = item.sourceURL, url.lowercased().contains(q) { return true }
                if item.type.displayName.lowercased().contains(q) { return true }
                if let place = item.placeName, place.lowercased().contains(q) { return true }
                return false
            }
        }
        // sort
        switch sortOption {
        case .dateNewest: items.sort { $0.dateAdded > $1.dateAdded }
        case .dateOldest: items.sort { $0.dateAdded < $1.dateAdded }
        case .modifiedNewest: items.sort { $0.dateModified > $1.dateModified }
        case .nameAsc: items.sort { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending }
        case .nameDesc: items.sort { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedDescending }
        case .typeAsc: items.sort { $0.type.displayName < $1.type.displayName }
        }
        if selection == .recentlyAdded {
            items = Array(items.prefix(50))
        }
        return items
    }
}

import Foundation

enum SidebarSelection: Hashable {
    case library
    case recentlyAdded
    case favorites
    case shelf(UUID)
    case tag(UUID)
    case board(UUID)
    case smartShelf(UUID)
    case trash
    case settings

    var title: String {
        switch self {
        case .library: return "Library"
        case .recentlyAdded: return "Recently Added"
        case .favorites: return "Favorites"
        case .shelf: return "Shelf"
        case .tag: return "Tag"
        case .board: return "Board"
        case .smartShelf: return "Smart Shelf"
        case .trash: return "Trash"
        case .settings: return "Settings"
        }
    }
}

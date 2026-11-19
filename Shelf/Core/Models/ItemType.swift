import Foundation

enum ItemType: String, Codable, CaseIterable, Identifiable {
    case link
    case article
    case image
    case video
    case music
    case book
    case pdf
    case document
    case file
    case note
    case quote
    case place
    case idea
    case other

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .link: return "Link"
        case .article: return "Article"
        case .image: return "Image"
        case .video: return "Video"
        case .music: return "Music"
        case .book: return "Book"
        case .pdf: return "PDF"
        case .document: return "Document"
        case .file: return "File"
        case .note: return "Note"
        case .quote: return "Quote"
        case .place: return "Place"
        case .idea: return "Idea"
        case .other: return "Other"
        }
    }

    var symbol: String {
        switch self {
        case .link: return "link"
        case .article: return "doc.text"
        case .image: return "photo"
        case .video: return "play.rectangle"
        case .music: return "music.note"
        case .book: return "book"
        case .pdf: return "doc.richtext"
        case .document: return "doc"
        case .file: return "doc.fill"
        case .note: return "note.text"
        case .quote: return "quote.opening"
        case .place: return "mappin"
        case .idea: return "lightbulb"
        case .other: return "square.grid.2x2"
        }
    }

    var defaultColor: String {
        switch self {
        case .link, .article: return "#007AFF"
        case .image: return "#FF2D55"
        case .video: return "#AF52DE"
        case .music: return "#FF9500"
        case .book: return "#5856D6"
        case .pdf, .document, .file: return "#8E8E93"
        case .note: return "#34C759"
        case .quote: return "#FFCC00"
        case .place: return "#00C7BE"
        case .idea: return "#FF6B35"
        case .other: return "#636366"
        }
    }
}

import Foundation
import SwiftData

enum DuplicateChecker {
    static func normalizedURL(_ url: String) -> String {
        var s = url.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if s.hasSuffix("/") { s.removeLast() }
        // remove common tracking params? keep simple
        return s
    }

    static func findDuplicateLink(url: String, in items: [Item]) -> Item? {
        let n = normalizedURL(url)
        return items.first { item in
            guard let su = item.sourceURL else { return false }
            return normalizedURL(su) == n
        }
    }

    static func findDuplicateFile(name: String, size: Int64, in items: [Item]) -> Item? {
        return items.first { item in
            item.attachments.contains { att in
                att.fileSize == size && (att.originalName == name || att.filename.contains(name))
            }
        }
    }
}

import Foundation

struct LinkMetadata {
    var title: String?
    var description: String?
    var imageURL: URL?
    var siteName: String?
    var domain: String?
}

final class MetadataService {
    static let shared = MetadataService()

    func fetch(for url: URL) async -> LinkMetadata {
        var meta = LinkMetadata(domain: url.host)
        do {
            var request = URLRequest(url: url)
            request.setValue("Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Safari/605.1.15", forHTTPHeaderField: "User-Agent")
            request.timeoutInterval = 15
            let (data, _) = try await URLSession.shared.data(for: request)
            guard let html = String(data: data, encoding: .utf8) ?? String(data: data, encoding: .ascii) else { return meta }
            meta.title = extractMeta(html: html, property: "og:title") ?? extractTag(html: html, tag: "title")
            meta.description = extractMeta(html: html, property: "og:description") ?? extractMeta(html: html, name: "description")
            meta.siteName = extractMeta(html: html, property: "og:site_name")
            if let img = extractMeta(html: html, property: "og:image") {
                meta.imageURL = URL(string: img, relativeTo: url)
            }
            if meta.title == nil {
                meta.title = url.host
            }
        } catch {
            meta.title = url.host
        }
        return meta
    }

    func downloadImage(from url: URL) async -> Data? {
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            return data
        } catch {
            return nil
        }
    }

    private func extractMeta(html: String, property: String) -> String? {
        // <meta property="og:title" content="...">
        let pattern = "<meta[^>]*property\\s*=\\s*\"?\(NSRegularExpression.escapedPattern(for: property))\"?[^>]*content\\s*=\\s*\"([^\"]*)\""
        if let val = regexFirst(html: html, pattern: pattern, group: 1) { return decodeHTML(val) }
        let pattern2 = "<meta[^>]*content\\s*=\\s*\"([^\"]*)\"[^>]*property\\s*=\\s*\"?\(NSRegularExpression.escapedPattern(for: property))\"?"
        if let val = regexFirst(html: html, pattern: pattern2, group: 1) { return decodeHTML(val) }
        return nil
    }

    private func extractMeta(html: String, name: String) -> String? {
        let pattern = "<meta[^>]*name\\s*=\\s*\"?\(NSRegularExpression.escapedPattern(for: name))\"?[^>]*content\\s*=\\s*\"([^\"]*)\""
        if let val = regexFirst(html: html, pattern: pattern, group: 1) { return decodeHTML(val) }
        let pattern2 = "<meta[^>]*content\\s*=\\s*\"([^\"]*)\"[^>]*name\\s*=\\s*\"?\(NSRegularExpression.escapedPattern(for: name))\"?"
        if let val = regexFirst(html: html, pattern: pattern2, group: 1) { return decodeHTML(val) }
        return nil
    }

    private func extractTag(html: String, tag: String) -> String? {
        let pattern = "<\(tag)[^>]*>(.*?)</\(tag)>"
        return regexFirst(html: html, pattern: pattern, group: 1)?.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func regexFirst(html: String, pattern: String, group: Int) -> String? {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive, .dotMatchesLineSeparators]) else { return nil }
        let range = NSRange(html.startIndex..., in: html)
        guard let match = regex.firstMatch(in: html, options: [], range: range) else { return nil }
        guard group < match.numberOfRanges, let r = Range(match.range(at: group), in: html) else { return nil }
        return String(html[r])
    }

    private func decodeHTML(_ s: String) -> String {
        var result = s
        let entities = ["&amp;": "&", "&lt;": "<", "&gt;": ">", "&quot;": "\"", "&#39;": "'", "&nbsp;": " "]
        for (k, v) in entities { result = result.replacingOccurrences(of: k, with: v) }
        return result
    }
}

import Foundation
import SwiftData

nonisolated enum SmartRuleField: String, Codable, CaseIterable, Identifiable {
    case type, tag, dateAdded, dateModified, favorite, fileExtension, fileSize, domain
    var id: String { rawValue }
    var label: String {
        switch self {
        case .type: return "Type"
        case .tag: return "Tag"
        case .dateAdded: return "Date Added"
        case .dateModified: return "Date Modified"
        case .favorite: return "Favorite"
        case .fileExtension: return "File Extension"
        case .fileSize: return "File Size"
        case .domain: return "Domain"
        }
    }
}

nonisolated enum SmartRuleOperator: String, Codable, CaseIterable, Identifiable {
    case equals, contains, notEquals, greaterThan, lessThan, withinDays
    var id: String { rawValue }
    var label: String {
        switch self {
        case .equals: return "is"
        case .contains: return "contains"
        case .notEquals: return "is not"
        case .greaterThan: return "greater than"
        case .lessThan: return "less than"
        case .withinDays: return "within days"
        }
    }
}

nonisolated struct SmartRule: Codable, Identifiable {
    var id: UUID = UUID()
    var field: SmartRuleField
    var op: SmartRuleOperator
    var value: String
}

nonisolated struct SmartShelfConfig: Codable {
    var rules: [SmartRule]
}

@Model
final class SmartShelf {
    var id: UUID = UUID()
    var name: String = ""
    var icon: String = "sparkle.magnifyingglass"
    var colorHex: String = "#5856D6"
    var configData: Data = Data()
    var dateCreated: Date = Date.now
    var dateModified: Date = Date.now

    var config: SmartShelfConfig {
        get { (try? JSONDecoder().decode(SmartShelfConfig.self, from: configData)) ?? SmartShelfConfig(rules: []) }
        set { configData = (try? JSONEncoder().encode(newValue)) ?? Data() }
    }

    init(name: String, icon: String = "sparkle.magnifyingglass", colorHex: String = "#5856D6", rules: [SmartRule] = []) {
        self.id = UUID()
        self.name = name
        self.icon = icon
        self.colorHex = colorHex
        self.configData = (try? JSONEncoder().encode(SmartShelfConfig(rules: rules))) ?? Data()
        self.dateCreated = .now
        self.dateModified = .now
    }
}

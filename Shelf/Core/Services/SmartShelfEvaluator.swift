import Foundation
import SwiftData

enum SmartShelfEvaluator {
    static func matches(item: Item, rules: [SmartRule]) -> Bool {
        guard !rules.isEmpty else { return true }
        return rules.allSatisfy { rule in evaluate(item: item, rule: rule) }
    }

    private static func evaluate(item: Item, rule: SmartRule) -> Bool {
        switch rule.field {
        case .type:
            return compareString(item.type.rawValue, rule.op, rule.value)
        case .tag:
            return item.tags.contains { compareString($0.name, rule.op, rule.value) }
        case .domain:
            return compareString(item.domain ?? "", rule.op, rule.value)
        case .fileExtension:
            let ext = item.sourceURL.map { URL(string: $0)?.pathExtension ?? "" } ?? ""
            return compareString(ext, rule.op, rule.value)
        case .favorite:
            let fav = item.isFavorite ? "true" : "false"
            return compareString(fav, rule.op, rule.value)
        case .dateAdded:
            return compareDate(item.dateAdded, rule.op, rule.value)
        case .dateModified:
            return compareDate(item.dateModified, rule.op, rule.value)
        case .fileSize:
            let size = item.fileSize ?? 0
            if let threshold = Int64(rule.value) {
                switch rule.op {
                case .greaterThan: return size > threshold
                case .lessThan: return size < threshold
                case .equals: return size == threshold
                default: return false
                }
            }
            return false
        }
    }

    private static func compareString(_ lhs: String, _ op: SmartRuleOperator, _ rhs: String) -> Bool {
        let l = lhs.lowercased()
        let r = rhs.lowercased()
        switch op {
        case .equals, .notEquals:
            let eq = l == r
            return op == .equals ? eq : !eq
        case .contains:
            return l.contains(r)
        default:
            return false
        }
    }

    private static func compareDate(_ date: Date, _ op: SmartRuleOperator, _ value: String) -> Bool {
        switch op {
        case .withinDays:
            guard let days = Int(value) else { return false }
            let cutoff = Calendar.current.date(byAdding: .day, value: -days, to: .now) ?? .now
            return date >= cutoff
        default:
            return false
        }
    }
}

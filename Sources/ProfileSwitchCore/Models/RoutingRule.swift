import Foundation

public enum RuleConditionType: String, CaseIterable, Codable, Identifiable, Sendable {
    case hostEquals
    case hostSuffix
    case urlContains
    case pathEquals
    case pathStartsWith
    case pathContains
    case urlRegex
    case sourceApp

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .hostEquals: return "Host equals"
        case .hostSuffix: return "Host ends with"
        case .urlContains: return "URL contains"
        case .pathEquals: return "Path equals"
        case .pathStartsWith: return "Path starts with"
        case .pathContains: return "Path contains"
        case .urlRegex: return "URL regex"
        case .sourceApp: return "Source app"
        }
    }

    public var placeholder: String {
        switch self {
        case .hostEquals: return "github.com"
        case .hostSuffix: return ".company.com"
        case .urlContains: return "meet.google.com"
        case .pathEquals: return "/admin"
        case .pathStartsWith: return "/work/"
        case .pathContains: return "/pull/"
        case .urlRegex: return "^https://.*\\.internal\\."
        case .sourceApp: return "com.tinyspeck.slackmacgap"
        }
    }
}

public struct RuleCondition: Identifiable, Hashable, Codable, Sendable {
    public var id: UUID
    public var type: RuleConditionType
    public var value: String
    public var isNegated: Bool

    public init(id: UUID = UUID(), type: RuleConditionType, value: String, isNegated: Bool = false) {
        self.id = id
        self.type = type
        self.value = value
        self.isNegated = isNegated
    }

    public var summary: String {
        let prefix = isNegated ? "NOT " : ""
        return "\(prefix)\(type.displayName) \"\(value)\""
    }

    public var canonicalKey: String {
        "\(type.rawValue)|\(isNegated)|\(value.trimmingCharacters(in: .whitespacesAndNewlines).lowercased())"
    }
}

public enum RuleMatchMode: String, CaseIterable, Codable, Identifiable, Sendable {
    case all
    case any

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .all: return "ALL (AND)"
        case .any: return "ANY (OR)"
        }
    }
}

public enum RuleAction: Hashable, Codable, Sendable {
    case openProfile(profileID: String)
    case askPicker

    public var isAsk: Bool {
        if case .askPicker = self { return true }
        return false
    }

    public var targetProfileID: String? {
        if case .openProfile(let id) = self { return id }
        return nil
    }
}

public struct RoutingRule: Identifiable, Hashable, Codable, Sendable {
    public var id: UUID
    public var name: String
    public var isEnabled: Bool
    public var matchMode: RuleMatchMode
    public var conditions: [RuleCondition]
    public var action: RuleAction

    public init(
        id: UUID = UUID(),
        name: String,
        isEnabled: Bool = true,
        matchMode: RuleMatchMode = .all,
        conditions: [RuleCondition],
        action: RuleAction
    ) {
        self.id = id
        self.name = name
        self.isEnabled = isEnabled
        self.matchMode = matchMode
        self.conditions = conditions
        self.action = action
    }

    public var signatureKey: String {
        let conds = conditions.map(\.canonicalKey).sorted().joined(separator: "&&")
        return "\(matchMode.rawValue)::\(conds)"
    }
}

public enum RuleMatchResult: Equatable, Sendable {
    case matched(rule: RoutingRule, action: RuleAction)
    case fallbackToDefault
}

public struct ManualProfileEntry: Identifiable, Hashable, Codable, Sendable {
    public var id: String { "\(bundleID)::\(profileDirectory)" }
    public var bundleID: String
    public var profileDirectory: String
    public var displayName: String
    public var subtitle: String?

    public init(bundleID: String, profileDirectory: String, displayName: String, subtitle: String? = nil) {
        self.bundleID = bundleID
        self.profileDirectory = profileDirectory.trimmingCharacters(in: .whitespacesAndNewlines)
        self.displayName = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleaned = subtitle?.trimmingCharacters(in: .whitespacesAndNewlines)
        self.subtitle = (cleaned?.isEmpty == false) ? cleaned : nil
    }
}

public struct PickerRequest: Identifiable, Sendable {
    public let id = UUID()
    public let urls: [URL]
    public let sourceBundleID: String?
    public let matchedRuleName: String?

    public init(urls: [URL], sourceBundleID: String?, matchedRuleName: String?) {
        self.urls = urls
        self.sourceBundleID = sourceBundleID
        self.matchedRuleName = matchedRuleName
    }
}

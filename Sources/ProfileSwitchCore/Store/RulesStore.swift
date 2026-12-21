import AppKit
import Foundation

@MainActor
public final class RulesStore: ObservableObject {
    public static let shared = RulesStore()

    @Published public var rules: [RoutingRule] = []
    @Published public var testURLText: String = "https://github.com"
    @Published public var testSourceBundleID: String = ""
    @Published public var editingRule: RoutingRule?
    @Published public var isPresentingEditor: Bool = false
    @Published public var statusMessage: String?

    private let defaults: UserDefaults
    private let rulesKey = "ProfileSwitch.RoutingRules.v1"

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        load()
    }

    public var conflictWarnings: [UUID: String] {
        RuleEngine.detectConflicts(in: rules)
    }

    public var enabledRuleCount: Int {
        rules.filter(\.isEnabled).count
    }

    public func load() {
        guard let data = defaults.data(forKey: rulesKey),
              let decoded = try? JSONDecoder().decode([RoutingRule].self, from: data) else {
            rules = []
            return
        }
        rules = decoded
    }

    public func save() {
        guard let data = try? JSONEncoder().encode(rules) else { return }
        defaults.set(data, forKey: rulesKey)
    }

    public func upsert(_ rule: RoutingRule) {
        if let index = rules.firstIndex(where: { $0.id == rule.id }) {
            rules[index] = rule
        } else {
            rules.append(rule)
        }
        save()
    }

    public func delete(id: UUID) {
        rules.removeAll { $0.id == id }
        save()
    }

    public func toggleEnabled(id: UUID) {
        guard let index = rules.firstIndex(where: { $0.id == id }) else { return }
        rules[index].isEnabled.toggle()
        save()
    }

    public func duplicate(id: UUID) {
        guard let index = rules.firstIndex(where: { $0.id == id }) else { return }
        var copy = rules[index]
        copy.id = UUID()
        copy.name = "\(copy.name) Copy"
        copy.conditions = copy.conditions.map {
            RuleCondition(type: $0.type, value: $0.value, isNegated: $0.isNegated)
        }
        rules.insert(copy, at: index + 1)
        save()
    }

    public func moveUp(id: UUID) {
        guard let index = rules.firstIndex(where: { $0.id == id }), index > 0 else { return }
        rules.swapAt(index, index - 1)
        save()
    }

    public func moveDown(id: UUID) {
        guard let index = rules.firstIndex(where: { $0.id == id }), index < rules.count - 1 else { return }
        rules.swapAt(index, index + 1)
        save()
    }

    public func startNewRule(defaultProfileID: String?) {
        let action: RuleAction = defaultProfileID.map { .openProfile(profileID: $0) } ?? .askPicker
        editingRule = RoutingRule(
            name: "New Rule",
            isEnabled: true,
            matchMode: .all,
            conditions: [RuleCondition(type: .hostSuffix, value: "")],
            action: action
        )
        isPresentingEditor = true
    }

    public func startEditing(_ rule: RoutingRule) {
        editingRule = rule
        isPresentingEditor = true
    }

    public func cancelEditing() {
        isPresentingEditor = false
        editingRule = nil
    }

    public func commitEditing() {
        guard var rule = editingRule else { return }
        rule.name = rule.name.trimmingCharacters(in: .whitespacesAndNewlines)
        if rule.name.isEmpty {
            rule.name = "Untitled Rule"
        }
        upsert(rule)
        isPresentingEditor = false
        editingRule = nil
    }

    public func exportJSONData() -> Data? {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try? encoder.encode(rules)
    }

    public func importJSONData(_ data: Data) {
        guard let imported = try? JSONDecoder().decode([RoutingRule].self, from: data) else {
            statusMessage = "Could not parse rules JSON file."
            return
        }
        rules = imported
        save()
        statusMessage = "Imported \(imported.count) rule(s)."
    }

    public func testMatch() -> RuleMatchResult? {
        guard let url = BrowserLauncher.parseWebURL(from: testURLText) else {
            return nil
        }
        let source = testSourceBundleID.trimmingCharacters(in: .whitespacesAndNewlines)
        return RuleEngine.evaluate(
            url: url,
            sourceBundleID: source.isEmpty ? nil : source,
            rules: rules
        )
    }
}

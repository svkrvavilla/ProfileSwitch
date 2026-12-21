import Foundation

public enum RuleEngine {
    public static func evaluate(
        url: URL,
        sourceBundleID: String?,
        rules: [RoutingRule]
    ) -> RuleMatchResult {
        for rule in rules where rule.isEnabled {
            if matches(rule: rule, url: url, sourceBundleID: sourceBundleID) {
                return .matched(rule: rule, action: rule.action)
            }
        }
        return .fallbackToDefault
    }

    public static func matches(
        rule: RoutingRule,
        url: URL,
        sourceBundleID: String?
    ) -> Bool {
        let validConditions = rule.conditions.filter {
            !$0.value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
        guard !validConditions.isEmpty else { return false }

        switch rule.matchMode {
        case .all:
            return validConditions.allSatisfy { evaluateCondition($0, url: url, sourceBundleID: sourceBundleID) }
        case .any:
            return validConditions.contains { evaluateCondition($0, url: url, sourceBundleID: sourceBundleID) }
        }
    }

    public static func evaluateCondition(
        _ condition: RuleCondition,
        url: URL,
        sourceBundleID: String?
    ) -> Bool {
        let raw = condition.value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !raw.isEmpty else { return false }

        let host = (url.host ?? "").lowercased()
        let path = url.path.isEmpty ? "/" : url.path
        let fullURL = url.absoluteString
        let needle = raw.lowercased()

        let rawMatch: Bool
        switch condition.type {
        case .hostEquals:
            let normalized = normalizeHost(needle)
            rawMatch = host == normalized
        case .hostSuffix:
            let normalized = normalizeHost(needle).trimmingCharacters(in: CharacterSet(charactersIn: "."))
            guard !normalized.isEmpty else { return false }
            rawMatch = host == normalized || host.hasSuffix(".\(normalized)")
        case .urlContains:
            rawMatch = fullURL.lowercased().contains(needle)
        case .pathEquals:
            let target = raw.hasPrefix("/") ? raw : "/\(raw)"
            rawMatch = path == target
        case .pathStartsWith:
            let target = raw.hasPrefix("/") ? raw : "/\(raw)"
            rawMatch = path.hasPrefix(target)
        case .pathContains:
            rawMatch = path.lowercased().contains(needle)
        case .urlRegex:
            guard let regex = try? NSRegularExpression(pattern: raw, options: [.caseInsensitive]) else {
                return false
            }
            let range = NSRange(fullURL.startIndex..<fullURL.endIndex, in: fullURL)
            rawMatch = regex.firstMatch(in: fullURL, options: [], range: range) != nil
        case .sourceApp:
            guard let source = sourceBundleID?.lowercased(), !source.isEmpty else {
                rawMatch = false
                break
            }
            rawMatch = source == needle
        }

        return condition.isNegated ? !rawMatch : rawMatch
    }

    /// Returns a map from rule ID to a warning message when an earlier enabled rule shadows or duplicates it.
    public static func detectConflicts(in rules: [RoutingRule]) -> [UUID: String] {
        var warnings: [UUID: String] = [:]
        var seenEnabled: [String: String] = [:]

        for rule in rules where rule.isEnabled {
            let validConditions = rule.conditions.filter {
                !$0.value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            }
            if validConditions.isEmpty {
                warnings[rule.id] = "No active conditions — rule will never match."
                continue
            }

            if validConditions.contains(where: { cond in
                cond.type == .urlRegex && (try? NSRegularExpression(pattern: cond.value.trimmingCharacters(in: .whitespacesAndNewlines))) == nil
            }) {
                warnings[rule.id] = "Invalid regular expression."
                continue
            }

            let sig = rule.signatureKey
            if let earlierName = seenEnabled[sig] {
                warnings[rule.id] = "Shadowed by earlier rule \"\(earlierName)\"."
            } else {
                seenEnabled[sig] = rule.name
            }
        }
        return warnings
    }

    private static func normalizeHost(_ input: String) -> String {
        var cleaned = input
        if cleaned.hasPrefix("https://") {
            cleaned = String(cleaned.dropFirst("https://".count))
        } else if cleaned.hasPrefix("http://") {
            cleaned = String(cleaned.dropFirst("http://".count))
        }
        if let slashIndex = cleaned.firstIndex(of: "/") {
            cleaned = String(cleaned[..<slashIndex])
        }
        return cleaned.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }
}

import Foundation
import Testing
@testable import ProfileSwitchCore

struct RuleEngineTests {
    @Test func evaluatesAllConditionTypesAndNegation() {
        let githubPR = URL(string: "https://app.github.com/org/repo/pull/42")!

        let rule = RoutingRule(
            name: "Work PRs",
            matchMode: .all,
            conditions: [
                RuleCondition(type: .hostSuffix, value: "github.com"),
                RuleCondition(type: .pathContains, value: "/pull/"),
                RuleCondition(type: .pathStartsWith, value: "/personal/", isNegated: true),
                RuleCondition(type: .sourceApp, value: "com.tinyspeck.slackmacgap"),
            ],
            action: .openProfile(profileID: "com.google.Chrome::Profile 1")
        )

        #expect(RuleEngine.matches(rule: rule, url: githubPR, sourceBundleID: "com.tinyspeck.slackmacgap"))
        #expect(!RuleEngine.matches(rule: rule, url: githubPR, sourceBundleID: "com.apple.mail"))
    }

    @Test func evaluatesAnyModeRegexAndHostEquals() {
        let rule = RoutingRule(
            name: "Docs or Internal",
            matchMode: .any,
            conditions: [
                RuleCondition(type: .hostEquals, value: "docs.example.com"),
                RuleCondition(type: .urlRegex, value: "^https://.*\\.internal\\."),
            ],
            action: .askPicker
        )

        #expect(RuleEngine.matches(rule: rule, url: URL(string: "https://docs.example.com/home")!, sourceBundleID: nil))
        #expect(RuleEngine.matches(rule: rule, url: URL(string: "https://ci.internal.corp/job/1")!, sourceBundleID: nil))
        #expect(!RuleEngine.matches(rule: rule, url: URL(string: "https://news.example.com")!, sourceBundleID: nil))
    }

    @Test func detectsShadowedAndInvalidRules() {
        let r1 = RoutingRule(
            name: "First",
            conditions: [RuleCondition(type: .hostEquals, value: "example.com")],
            action: .openProfile(profileID: "a")
        )
        let r2 = RoutingRule(
            name: "Duplicate",
            conditions: [RuleCondition(type: .hostEquals, value: "EXAMPLE.COM")],
            action: .openProfile(profileID: "b")
        )
        let r3 = RoutingRule(
            name: "Bad Regex",
            conditions: [RuleCondition(type: .urlRegex, value: "[unclosed")],
            action: .askPicker
        )

        let warnings = RuleEngine.detectConflicts(in: [r1, r2, r3])
        #expect(warnings[r1.id] == nil)
        #expect(warnings[r2.id]?.contains("First") == true)
        #expect(warnings[r3.id]?.contains("regular expression") == true)
    }

    @Test func respectsPriorityAndSkipsDisabledRules() {
        let disabled = RoutingRule(
            name: "Disabled",
            isEnabled: false,
            conditions: [RuleCondition(type: .hostEquals, value: "github.com")],
            action: .openProfile(profileID: "disabled")
        )
        let first = RoutingRule(
            name: "First",
            conditions: [RuleCondition(type: .hostSuffix, value: "github.com")],
            action: .openProfile(profileID: "work")
        )
        let second = RoutingRule(
            name: "Second",
            conditions: [RuleCondition(type: .hostEquals, value: "github.com")],
            action: .openProfile(profileID: "personal")
        )

        let result = RuleEngine.evaluate(
            url: URL(string: "https://github.com/org/repo")!,
            sourceBundleID: nil,
            rules: [disabled, first, second]
        )
        #expect(result == .matched(rule: first, action: .openProfile(profileID: "work")))

        let miss = RuleEngine.evaluate(
            url: URL(string: "https://example.org")!,
            sourceBundleID: nil,
            rules: [disabled, first, second]
        )
        #expect(miss == .fallbackToDefault)
    }
}

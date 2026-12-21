import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct RulesSettingsView: View {
    @ObservedObject var store: BrowserStore
    @ObservedObject var rulesStore: RulesStore

    private var installedSourceApps: [(name: String, bundleID: String)] {
        let running = NSWorkspace.shared.runningApplications
            .compactMap { app -> (String, String)? in
                guard let id = app.bundleIdentifier,
                      let name = app.localizedName,
                      !name.isEmpty,
                      app.activationPolicy == .regular else { return nil }
                return (name, id)
            }
        var seen = Set<String>()
        return running
            .filter { seen.insert($0.1).inserted }
            .sorted { $0.0.localizedCaseInsensitiveCompare($1.0) == .orderedAscending }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            headerRow

            if let msg = rulesStore.statusMessage {
                HStack(spacing: 6) {
                    Image(systemName: "info.circle.fill")
                        .foregroundStyle(Color.accentColor)
                    Text(msg)
                        .font(.caption)
                    Spacer()
                    Button("Dismiss") {
                        rulesStore.statusMessage = nil
                    }
                    .buttonStyle(.plain)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Color.accentColor.opacity(0.1), in: RoundedRectangle(cornerRadius: 8))
            }

            if rulesStore.isPresentingEditor, rulesStore.editingRule != nil {
                ruleEditorCard
            }

            ruleListCard

            ruleTesterCard
        }
        .padding(20)
    }

    private var headerRow: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Link Routing Rules")
                    .font(.title3.weight(.semibold))
                Text("Rules run top-to-bottom on incoming http/https links. Unmatched links open in your Active Default profile.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            HStack(spacing: 6) {
                Button("Import") {
                    importRules()
                }
                .controlSize(.small)

                Button("Export") {
                    exportRules()
                }
                .controlSize(.small)
                .disabled(rulesStore.rules.isEmpty)

                Button {
                    rulesStore.startNewRule(defaultProfileID: store.selectedProfile?.id)
                } label: {
                    Label("Add Rule", systemImage: "plus")
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
            }
        }
    }

    private var ruleListCard: some View {
        let conflicts = rulesStore.conflictWarnings

        return VStack(alignment: .leading, spacing: 0) {
            if rulesStore.rules.isEmpty {
                VStack(spacing: 6) {
                    Image(systemName: "arrow.triangle.swap")
                        .font(.system(size: 22))
                        .foregroundStyle(.tertiary)
                    Text("No routing rules yet")
                        .font(.subheadline.weight(.medium))
                    Text("Add rules to send specific domains, paths, regexes, or links from apps like Slack and Mail to a chosen profile.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 380)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 28)
            } else {
                ScrollView(.vertical, showsIndicators: true) {
                    VStack(spacing: 6) {
                        ForEach(Array(rulesStore.rules.enumerated()), id: \.element.id) { index, rule in
                            ruleRow(rule, index: index, total: rulesStore.rules.count, conflict: conflicts[rule.id])
                        }
                    }
                    .padding(10)
                }
                .frame(minHeight: 140, maxHeight: 240)
            }
        }
        .background(Color.primary.opacity(0.04), in: RoundedRectangle(cornerRadius: 10))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .strokeBorder(Color.primary.opacity(0.09), lineWidth: 0.75)
        )
    }

    private func ruleRow(_ rule: RoutingRule, index: Int, total: Int, conflict: String?) -> some View {
        HStack(spacing: 10) {
            Toggle("", isOn: Binding(
                get: { rule.isEnabled },
                set: { _ in rulesStore.toggleEnabled(id: rule.id) }
            ))
            .toggleStyle(.switch)
            .controlSize(.mini)
            .labelsHidden()

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(rule.name)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(rule.isEnabled ? .primary : .secondary)

                    Text(rule.matchMode.rawValue.uppercased())
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1)
                        .background(Color.primary.opacity(0.08), in: RoundedRectangle(cornerRadius: 4))

                    Image(systemName: "arrow.right")
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(.tertiary)

                    Text(actionLabel(rule.action))
                        .font(.caption.weight(.medium))
                        .foregroundStyle(rule.action.isAsk ? Color.orange : Color.accentColor)
                }

                Text(rule.conditions.map(\.summary).joined(separator: rule.matchMode == .all ? "  AND  " : "  OR  "))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)

                if let conflict {
                    Label(conflict, systemImage: "exclamationmark.triangle.fill")
                        .font(.caption2)
                        .foregroundStyle(.orange)
                }
            }

            Spacer(minLength: 6)

            HStack(spacing: 3) {
                Button {
                    rulesStore.moveUp(id: rule.id)
                } label: {
                    Image(systemName: "chevron.up")
                }
                .disabled(index == 0)
                .help("Move up (higher priority)")

                Button {
                    rulesStore.moveDown(id: rule.id)
                } label: {
                    Image(systemName: "chevron.down")
                }
                .disabled(index >= total - 1)
                .help("Move down (lower priority)")

                Button {
                    rulesStore.startEditing(rule)
                } label: {
                    Image(systemName: "pencil")
                }
                .help("Edit rule")

                Button {
                    rulesStore.duplicate(id: rule.id)
                } label: {
                    Image(systemName: "doc.on.doc")
                }
                .help("Duplicate rule")

                Button {
                    rulesStore.delete(id: rule.id)
                } label: {
                    Image(systemName: "trash")
                        .foregroundStyle(.red)
                }
                .help("Delete rule")
            }
            .buttonStyle(.borderless)
            .controlSize(.small)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(Color.primary.opacity(0.045), in: RoundedRectangle(cornerRadius: 8))
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .strokeBorder(conflict != nil ? Color.orange.opacity(0.35) : Color.primary.opacity(0.07), lineWidth: 0.75)
        )
    }

    private var ruleEditorCard: some View {
        let draftBinding = Binding<RoutingRule>(
            get: {
                rulesStore.editingRule ?? RoutingRule(
                    name: "New Rule",
                    conditions: [RuleCondition(type: .hostSuffix, value: "")],
                    action: .askPicker
                )
            },
            set: { rulesStore.editingRule = $0 }
        )

        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Edit Rule")
                    .font(.subheadline.weight(.semibold))
                Spacer()
                Button("Cancel") {
                    rulesStore.cancelEditing()
                }
                .controlSize(.small)
                Button("Save Rule") {
                    rulesStore.commitEditing()
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
            }

            HStack(spacing: 10) {
                TextField("Rule name (e.g. Work GitHub)", text: draftBinding.name)
                    .textFieldStyle(.roundedBorder)

                Picker("Match", selection: draftBinding.matchMode) {
                    ForEach(RuleMatchMode.allCases) { mode in
                        Text(mode.displayName).tag(mode)
                    }
                }
                .frame(width: 155)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("CONDITIONS")
                    .font(.system(size: 9.5, weight: .bold))
                    .foregroundStyle(.secondary)

                ForEach(draftBinding.conditions) { $condition in
                    HStack(spacing: 6) {
                        Toggle("NOT", isOn: $condition.isNegated)
                            .toggleStyle(.checkbox)
                            .controlSize(.small)
                            .frame(width: 48)

                        Picker("", selection: $condition.type) {
                            ForEach(RuleConditionType.allCases) { type in
                                Text(type.displayName).tag(type)
                            }
                        }
                        .labelsHidden()
                        .frame(width: 138)

                        TextField(condition.type.placeholder, text: $condition.value)
                            .textFieldStyle(.roundedBorder)

                        if condition.type == .sourceApp && !installedSourceApps.isEmpty {
                            Menu("Pick App") {
                                ForEach(installedSourceApps, id: \.bundleID) { app in
                                    Button("\(app.name) (\(app.bundleID))") {
                                        condition.value = app.bundleID
                                    }
                                }
                            }
                            .frame(width: 82)
                        }

                        Button {
                            var copy = draftBinding.wrappedValue
                            copy.conditions.removeAll { $0.id == condition.id }
                            if copy.conditions.isEmpty {
                                copy.conditions.append(RuleCondition(type: .hostSuffix, value: ""))
                            }
                            rulesStore.editingRule = copy
                        } label: {
                            Image(systemName: "minus.circle")
                                .foregroundStyle(.secondary)
                        }
                        .buttonStyle(.borderless)
                    }
                }

                Button {
                    var copy = draftBinding.wrappedValue
                    copy.conditions.append(RuleCondition(type: .urlContains, value: ""))
                    rulesStore.editingRule = copy
                } label: {
                    Label("Add Condition", systemImage: "plus")
                }
                .controlSize(.small)
            }

            HStack(spacing: 10) {
                Text("Action")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)

                Picker("Action", selection: Binding<String>(
                    get: {
                        switch draftBinding.wrappedValue.action {
                        case .askPicker: return "__ask__"
                        case .openProfile(let id): return id
                        }
                    },
                    set: { newValue in
                        var copy = draftBinding.wrappedValue
                        if newValue == "__ask__" {
                            copy.action = .askPicker
                        } else {
                            copy.action = .openProfile(profileID: newValue)
                        }
                        rulesStore.editingRule = copy
                    }
                )) {
                    Text("Ask (show picker window)").tag("__ask__")
                    Divider()
                    ForEach(store.allProfiles) { profile in
                        Text(profile.summaryLabel).tag(profile.id)
                    }
                }
                .labelsHidden()
                .frame(maxWidth: 320)
            }
        }
        .padding(12)
        .background(Color.accentColor.opacity(0.06), in: RoundedRectangle(cornerRadius: 10))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .strokeBorder(Color.accentColor.opacity(0.28), lineWidth: 0.75)
        )
    }

    private var ruleTesterCard: some View {
        let match = rulesStore.testMatch()

        return VStack(alignment: .leading, spacing: 8) {
            Text("TEST URL MATCH")
                .font(.system(size: 9.5, weight: .bold))
                .foregroundStyle(.secondary)

            HStack(spacing: 8) {
                TextField("https://github.com/...", text: $rulesStore.testURLText)
                    .textFieldStyle(.roundedBorder)

                TextField("Source bundle ID (optional)", text: $rulesStore.testSourceBundleID)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 210)
            }

            HStack(spacing: 8) {
                if let match {
                    switch match {
                    case .matched(let rule, let action):
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                        Text("Matches \"\(rule.name)\" → \(actionLabel(action))")
                            .font(.caption.weight(.medium))
                    case .fallbackToDefault:
                        Image(systemName: "arrow.uturn.right.circle")
                            .foregroundStyle(.secondary)
                        Text("No rule matched → Active Default (\(store.selectedProfile?.summaryLabel ?? "None"))")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                } else {
                    Image(systemName: "exclamationmark.circle")
                        .foregroundStyle(.orange)
                    Text("Enter a valid http:// or https:// URL.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                if let url = BrowserLauncher.parseWebURL(from: rulesStore.testURLText) {
                    Button("Test Open") {
                        let source = rulesStore.testSourceBundleID.trimmingCharacters(in: .whitespacesAndNewlines)
                        store.handleIncomingURLs([url], sourceBundleID: source.isEmpty ? nil : source)
                    }
                    .controlSize(.small)
                }
            }
        }
        .padding(12)
        .background(Color.primary.opacity(0.04), in: RoundedRectangle(cornerRadius: 10))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .strokeBorder(Color.primary.opacity(0.09), lineWidth: 0.75)
        )
    }

    private func actionLabel(_ action: RuleAction) -> String {
        switch action {
        case .askPicker:
            return "Ask (Picker)"
        case .openProfile(let profileID):
            return store.profile(withID: profileID)?.summaryLabel ?? "Missing profile (\(profileID))"
        }
    }

    private func exportRules() {
        guard let data = rulesStore.exportJSONData() else { return }
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "profileswitch-rules.json"
        panel.allowedContentTypes = [.json]
        if panel.runModal() == .OK, let url = panel.url {
            try? data.write(to: url)
            rulesStore.statusMessage = "Exported rules to \(url.lastPathComponent)."
        }
    }

    private func importRules() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json]
        panel.allowsMultipleSelection = false
        if panel.runModal() == .OK, let url = panel.url, let data = try? Data(contentsOf: url) {
            rulesStore.importJSONData(data)
        }
    }
}

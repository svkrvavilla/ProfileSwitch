import AppKit
import Combine
import Foundation

public enum SettingsTab: String, CaseIterable, Identifiable, Sendable {
    case general
    case rules
    case permissions

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .general: return "General"
        case .rules: return "Rules"
        case .permissions: return "Permissions"
        }
    }

    public var systemImage: String {
        switch self {
        case .general: return "gearshape"
        case .rules: return "arrow.triangle.swap"
        case .permissions: return "lock.shield"
        }
    }
}

@MainActor
public final class BrowserStore: ObservableObject {
    public static let shared = BrowserStore()

    @Published public var groups: [BrowserGroup] = []
    @Published public var selectedProfileID: String?
    @Published public var pinnedProfileIDs: [String] = []
    @Published public var collapsedBundleIDs: Set<String> = []
    @Published public var manualProfiles: [ManualProfileEntry] = []
    @Published public var showWholeAppBrowsers: Bool = true
    @Published public var isSystemDefault: Bool = false
    @Published public var launchAtLogin: Bool = false

    // Transient UI state (kept on ObservableObject so CLT SDK builds without SwiftUIMacros)
    @Published public var searchText: String = ""
    @Published public var hoveredProfileID: String?
    @Published public var copiedFeedbackKey: String?
    @Published public var diagnosticsCopied: Bool = false
    @Published public var listContentHeight: CGFloat = 0
    @Published public var selectedSettingsTab: SettingsTab = .general

    // Manual profile form state
    @Published public var manualBrowserBundleID: String = ""
    @Published public var manualProfileDir: String = ""
    @Published public var manualProfileName: String = ""
    @Published public var manualProfileSubtitle: String = ""

    // Quick picker state (for "Ask" rules)
    @Published public var activePickerRequest: PickerRequest?

    // Callback hooks installed by the window controllers
    public var onOpenSettings: ((SettingsTab) -> Void)?
    public var onOpenPicker: ((PickerRequest) -> Void)?
    public var onClosePicker: (() -> Void)?

    private let defaults: UserDefaults
    private let selectedIDKey = "ProfileSwitch.SelectedProfileID"
    private let pinnedIDsKey = "ProfileSwitch.PinnedProfileIDs"
    private let collapsedBundleIDsKey = "ProfileSwitch.CollapsedBundleIDs"
    private let showWholeAppKey = "ProfileSwitch.ShowWholeAppBrowsers"
    private let manualProfilesKey = "ProfileSwitch.ManualProfiles.v1"
    private var iconCache: [String: NSImage] = [:]
    private var recentURLs: [String: Date] = [:]

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.selectedProfileID = defaults.string(forKey: selectedIDKey)
        self.pinnedProfileIDs = defaults.stringArray(forKey: pinnedIDsKey) ?? []
        self.collapsedBundleIDs = Set(defaults.stringArray(forKey: collapsedBundleIDsKey) ?? [])
        if defaults.object(forKey: showWholeAppKey) != nil {
            self.showWholeAppBrowsers = defaults.bool(forKey: showWholeAppKey)
        } else {
            self.showWholeAppBrowsers = true
        }
        if let data = defaults.data(forKey: manualProfilesKey),
           let decoded = try? JSONDecoder().decode([ManualProfileEntry].self, from: data) {
            self.manualProfiles = decoded
        }
        refreshAll()
    }

    public var accessDeniedGroups: [BrowserGroup] {
        groups.filter(\.profileAccessDenied)
    }

    public var profileCapableGroups: [BrowserGroup] {
        groups.filter { $0.engine == .chromium || $0.engine == .firefox }
    }

    public var visibleGroups: [BrowserGroup] {
        groups.filter { group in
            showWholeAppBrowsers || !group.isWholeAppOnly || group.profileAccessDenied || group.profiles.contains(where: { $0.id == selectedProfileID })
        }
    }

    public var allProfiles: [BrowserProfile] {
        groups.flatMap(\.profiles)
    }

    public var totalBrowserCount: Int {
        visibleGroups.count
    }

    public var totalProfileCount: Int {
        visibleGroups.reduce(0) { $0 + $1.profiles.count }
    }

    public var selectedProfile: BrowserProfile? {
        if let id = selectedProfileID, let match = allProfiles.first(where: { $0.id == id }) {
            return match
        }
        return allProfiles.first
    }

    public var pinnedProfiles: [BrowserProfile] {
        let query = normalizedQuery
        let profileMap = Dictionary(uniqueKeysWithValues: allProfiles.map { ($0.id, $0) })
        return pinnedProfileIDs.compactMap { id in
            guard let profile = profileMap[id] else { return nil }
            if query.isEmpty { return profile }
            return matchesQuery(profile, query: query) ? profile : nil
        }
    }

    public var filteredGroups: [BrowserGroup] {
        let query = normalizedQuery
        guard !query.isEmpty else { return visibleGroups }

        return visibleGroups.compactMap { group in
            let browserMatches = group.browserName.lowercased().contains(query)
            let matches = browserMatches
                ? group.profiles
                : group.profiles.filter { matchesQuery($0, query: query) }

            guard !matches.isEmpty else { return nil }
            return BrowserGroup(
                bundleID: group.bundleID,
                browserName: group.browserName,
                appPath: group.appPath,
                engine: group.engine,
                supportRelativePath: group.supportRelativePath,
                profiles: matches,
                status: group.status
            )
        }
    }

    public var hasClipboardWebURL: Bool {
        clipboardWebURL() != nil
    }

    private var normalizedQuery: String {
        searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    private func matchesQuery(_ profile: BrowserProfile, query: String) -> Bool {
        profile.browserName.lowercased().contains(query) ||
            profile.profileName.lowercased().contains(query) ||
            (profile.subtitle?.lowercased().contains(query) ?? false) ||
            (profile.profileDirectory?.lowercased().contains(query) ?? false)
    }

    public func refreshAll() {
        let discovered = BrowserDiscoveryService.discoverAll()
        groups = mergeManualProfiles(into: discovered)

        if manualBrowserBundleID.isEmpty,
           let preferred = profileCapableGroups.first(where: \.profileAccessDenied) ?? profileCapableGroups.first {
            manualBrowserBundleID = preferred.bundleID
        }

        if selectedProfileID == nil || !allProfiles.contains(where: { $0.id == selectedProfileID }) {
            if let first = allProfiles.first {
                selectDefault(first)
            }
        }
        refreshDefaultStatus()
        refreshLaunchAtLoginStatus()
    }

    private func mergeManualProfiles(into discovered: [BrowserGroup]) -> [BrowserGroup] {
        guard !manualProfiles.isEmpty else { return discovered }
        return discovered.map { group in
            let extras = manualProfiles.filter { $0.bundleID == group.bundleID }
            guard !extras.isEmpty else { return group }

            var merged = group.profiles.filter { !$0.isSingleAppFallback }
            var existingIDs = Set(merged.map(\.id))

            for entry in extras {
                let profileID = "\(group.bundleID)::\(entry.profileDirectory)"
                guard existingIDs.insert(profileID).inserted else { continue }
                merged.append(
                    BrowserProfile(
                        id: profileID,
                        browserName: group.browserName,
                        bundleID: group.bundleID,
                        appPath: group.appPath,
                        profileName: entry.displayName.isEmpty ? entry.profileDirectory : entry.displayName,
                        subtitle: entry.subtitle,
                        profileDirectory: entry.profileDirectory,
                        engine: group.engine,
                        isBrowserDefault: false,
                        isManual: true
                    )
                )
            }

            if merged.isEmpty {
                merged = group.profiles
            }

            return BrowserGroup(
                bundleID: group.bundleID,
                browserName: group.browserName,
                appPath: group.appPath,
                engine: group.engine,
                supportRelativePath: group.supportRelativePath,
                profiles: merged,
                status: group.status
            )
        }
    }

    public func addManualProfile() {
        let dir = manualProfileDir.trimmingCharacters(in: .whitespacesAndNewlines)
        let name = manualProfileName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !manualBrowserBundleID.isEmpty, !dir.isEmpty else { return }

        let entry = ManualProfileEntry(
            bundleID: manualBrowserBundleID,
            profileDirectory: dir,
            displayName: name.isEmpty ? dir : name,
            subtitle: manualProfileSubtitle
        )
        manualProfiles.removeAll { $0.id == entry.id }
        manualProfiles.append(entry)
        saveManualProfiles()

        manualProfileDir = ""
        manualProfileName = ""
        manualProfileSubtitle = ""
        refreshAll()
    }

    public func removeManualProfile(_ entry: ManualProfileEntry) {
        manualProfiles.removeAll { $0.id == entry.id }
        saveManualProfiles()
        refreshAll()
    }

    private func saveManualProfiles() {
        guard let data = try? JSONEncoder().encode(manualProfiles) else { return }
        defaults.set(data, forKey: manualProfilesKey)
    }

    public func profile(withID id: String) -> BrowserProfile? {
        allProfiles.first { $0.id == id }
    }

    public func openSettings(tab: SettingsTab = .general) {
        selectedSettingsTab = tab
        onOpenSettings?(tab)
    }

    public func refreshDefaultStatus() {
        isSystemDefault = SystemIntegration.isSystemDefaultBrowser()
    }

    public func setAsSystemDefault() {
        SystemIntegration.setAsSystemDefaultBrowser { [weak self] isDefault in
            Task { @MainActor in
                self?.isSystemDefault = isDefault
            }
        }
    }

    public func openDefaultBrowserSettings() {
        SystemIntegration.openDefaultBrowserSettings()
    }

    public func openFullDiskAccessSettings() {
        SystemIntegration.openFullDiskAccessSettings()
    }

    public func revealSelfInFinder() {
        SystemIntegration.revealSelfInFinder()
    }

    public func relaunchApp() {
        SystemIntegration.relaunchApp()
    }

    public func revealSupportFolder(for group: BrowserGroup) {
        guard let url = group.supportFolderURL else { return }
        SystemIntegration.revealFolderInFinder(url)
    }

    public func copySupportFolderPath(for group: BrowserGroup) {
        guard let path = group.supportFolderURL?.path else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(path, forType: .string)
        copiedFeedbackKey = group.bundleID
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(1.8))
            if self?.copiedFeedbackKey == group.bundleID {
                self?.copiedFeedbackKey = nil
            }
        }
    }

    public func refreshLaunchAtLoginStatus() {
        launchAtLogin = SystemIntegration.isLaunchAtLoginEnabled()
    }

    public func setLaunchAtLogin(_ enabled: Bool) {
        launchAtLogin = SystemIntegration.setLaunchAtLogin(enabled)
    }

    public func setShowWholeAppBrowsers(_ enabled: Bool) {
        showWholeAppBrowsers = enabled
        defaults.set(enabled, forKey: showWholeAppKey)
    }

    public func icon(for appPath: String) -> NSImage {
        if let cached = iconCache[appPath] {
            return cached
        }
        let icon = NSWorkspace.shared.icon(forFile: appPath)
        icon.size = NSSize(width: 32, height: 32)
        iconCache[appPath] = icon
        return icon
    }

    public func appName(forBundleID bundleID: String?) -> String? {
        guard let bundleID, !bundleID.isEmpty else { return nil }
        if let running = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).first,
           let name = running.localizedName {
            return name
        }
        if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) {
            return url.deletingPathExtension().lastPathComponent
        }
        return bundleID
    }

    public func selectDefault(_ profile: BrowserProfile) {
        selectedProfileID = profile.id
        defaults.set(profile.id, forKey: selectedIDKey)
    }

    public func isPinned(_ profile: BrowserProfile) -> Bool {
        pinnedProfileIDs.contains(profile.id)
    }

    public func togglePin(_ profile: BrowserProfile) {
        if let index = pinnedProfileIDs.firstIndex(of: profile.id) {
            pinnedProfileIDs.remove(at: index)
        } else {
            pinnedProfileIDs.append(profile.id)
        }
        defaults.set(pinnedProfileIDs, forKey: pinnedIDsKey)
    }

    public func isCollapsed(_ group: BrowserGroup) -> Bool {
        if !normalizedQuery.isEmpty {
            return false
        }
        return collapsedBundleIDs.contains(group.bundleID)
    }

    public func toggleCollapsed(_ group: BrowserGroup) {
        if collapsedBundleIDs.contains(group.bundleID) {
            collapsedBundleIDs.remove(group.bundleID)
        } else {
            collapsedBundleIDs.insert(group.bundleID)
        }
        defaults.set(Array(collapsedBundleIDs).sorted(), forKey: collapsedBundleIDsKey)
    }

    /// Routes incoming web URLs through RulesStore first, falling back to Active Default.
    /// Deduplicates identical URLs fired simultaneously by both kAEGetURL and application(_:open:).
    public func handleIncomingURLs(_ urls: [URL], sourceBundleID: String?) {
        let webURLs = BrowserLauncher.filterWebURLs(urls)
        guard !webURLs.isEmpty else { return }

        let now = Date()
        recentURLs = recentURLs.filter { now.timeIntervalSince($0.value) < 0.75 }

        let freshURLs = webURLs.filter { url in
            let key = url.absoluteString
            if recentURLs[key] != nil {
                return false
            }
            recentURLs[key] = now
            return true
        }
        guard !freshURLs.isEmpty else { return }

        if groups.isEmpty {
            refreshAll()
        }

        let rules = RulesStore.shared.rules
        for url in freshURLs {
            let match = RuleEngine.evaluate(url: url, sourceBundleID: sourceBundleID, rules: rules)
            switch match {
            case .matched(let rule, let action):
                switch action {
                case .openProfile(let profileID):
                    if let target = profile(withID: profileID) ?? selectedProfile {
                        BrowserLauncher.launch(target, urls: [url])
                    }
                case .askPicker:
                    let request = PickerRequest(
                        urls: [url],
                        sourceBundleID: sourceBundleID,
                        matchedRuleName: rule.name
                    )
                    activePickerRequest = request
                    onOpenPicker?(request)
                }
            case .fallbackToDefault:
                if let target = selectedProfile {
                    BrowserLauncher.launch(target, urls: [url])
                }
            }
        }
    }

    public func completePickerSelection(_ profile: BrowserProfile, makeDefault: Bool = false) {
        if makeDefault {
            selectDefault(profile)
        }
        if let request = activePickerRequest {
            BrowserLauncher.launch(profile, urls: request.urls)
        }
        dismissPicker()
    }

    public func dismissPicker() {
        activePickerRequest = nil
        onClosePicker?()
    }

    public func launch(_ profile: BrowserProfile, urls: [URL] = []) {
        BrowserLauncher.launch(profile, urls: urls)
    }

    public func clipboardWebURL() -> URL? {
        BrowserLauncher.parseWebURL(from: NSPasteboard.general.string(forType: .string))
    }

    public func openClipboardURL(in profile: BrowserProfile) {
        guard let url = clipboardWebURL() else { return }
        launch(profile, urls: [url])
    }

    public func copyProfileID(_ profile: BrowserProfile) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(profile.id, forType: .string)
    }

    public func revealInFinder(_ profile: BrowserProfile) {
        BrowserLauncher.revealInFinder(profile)
    }

    public func copyDiagnostics() {
        let report = BrowserDiscoveryService.diagnosticsReport(
            groups: groups,
            selectedProfileID: selectedProfileID,
            isSystemDefault: isSystemDefault,
            launchAtLogin: launchAtLogin
        )
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(report, forType: .string)
        diagnosticsCopied = true

        Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(2))
            self?.diagnosticsCopied = false
        }
    }

    public func updateListContentHeight(_ newHeight: CGFloat) {
        guard newHeight > 0, abs(newHeight - listContentHeight) >= 1 else { return }
        listContentHeight = newHeight
    }

    public func setHovered(_ profileID: String?, isHovered: Bool) {
        if isHovered {
            hoveredProfileID = profileID
        } else if hoveredProfileID == profileID {
            hoveredProfileID = nil
        }
    }
}

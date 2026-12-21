import AppKit
import SwiftUI

private struct ListContentHeightKey: PreferenceKey {
    static var defaultValue: CGFloat = 0

    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}

public struct MenuBarContentView: View {
    @ObservedObject var store: BrowserStore
    @ObservedObject var rulesStore: RulesStore

    public init(store: BrowserStore, rulesStore: RulesStore) {
        self.store = store
        self.rulesStore = rulesStore
    }

    private var clampedListHeight: CGFloat {
        if store.filteredGroups.isEmpty && store.pinnedProfiles.isEmpty {
            return 88
        }
        if store.listContentHeight <= 0 {
            return 220
        }
        return min(max(store.listContentHeight, 88), 252)
    }

    public var body: some View {
        VStack(spacing: 0) {
            headerSection

            if !store.isSystemDefault {
                defaultWarningBanner
            }

            if let active = store.selectedProfile {
                activeDefaultCard(active)
            }

            if !store.accessDeniedGroups.isEmpty {
                compactPermissionStrip(store.accessDeniedGroups.count)
            }

            searchBar

            Divider()

            // Regular VStack (not LazyVStack) paired with measured height so MenuBarExtra(.window)
            // never collapses the ScrollView to 0 pt on macOS 27+.
            ScrollView(.vertical, showsIndicators: true) {
                VStack(alignment: .leading, spacing: 10) {
                    let pinned = store.pinnedProfiles
                    let groups = store.filteredGroups

                    if pinned.isEmpty && groups.isEmpty {
                        emptyStateView
                    } else {
                        if !pinned.isEmpty {
                            pinnedSection(pinned)
                        }

                        ForEach(groups) { group in
                            browserGroupSection(group)
                        }
                    }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    GeometryReader { proxy in
                        Color.clear.preference(key: ListContentHeightKey.self, value: proxy.size.height)
                    }
                )
            }
            .frame(height: clampedListHeight)
            .onPreferenceChange(ListContentHeightKey.self) { height in
                store.updateListContentHeight(height)
            }

            Divider()

            footerSection
        }
        .frame(width: 320)
        .onAppear {
            store.refreshAll()
        }
    }

    private var headerSection: some View {
        HStack(spacing: 6) {
            VStack(alignment: .leading, spacing: 1) {
                Text("ProfileSwitch")
                    .font(.system(size: 13, weight: .semibold))
                HStack(spacing: 4) {
                    Circle()
                        .fill(store.isSystemDefault ? Color.green : Color.orange)
                        .frame(width: 6, height: 6)
                    Text(store.isSystemDefault ? "Router active" : "Not default yet")
                        .font(.caption2)
                        .foregroundStyle(store.isSystemDefault ? .secondary : Color.orange)
                }
            }

            Spacer()

            Button {
                store.refreshAll()
            } label: {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 11.5, weight: .semibold))
                    .frame(width: 22, height: 22)
            }
            .buttonStyle(.borderless)
            .accessibilityLabel("Rescan installed browsers and profiles")
            .help("Rescan installed browsers and profiles")

            Button {
                store.openSettings(tab: .general)
            } label: {
                Image(systemName: "gearshape")
                    .font(.system(size: 11.5, weight: .semibold))
                    .frame(width: 22, height: 22)
            }
            .buttonStyle(.borderless)
            .accessibilityLabel("Open ProfileSwitch Settings")
            .help("Settings, Rules & Permissions")
        }
        .padding(.horizontal, 12)
        .padding(.top, 10)
        .padding(.bottom, 7)
    }

    private var defaultWarningBanner: some View {
        HStack(spacing: 6) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 11))
                .foregroundStyle(.orange)
            Text("Set as default to route links.")
                .font(.caption2)
            Spacer()
            Button("Set Default") {
                store.setAsSystemDefault()
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.mini)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(Color.orange.opacity(0.14), in: RoundedRectangle(cornerRadius: 7))
        .padding(.horizontal, 10)
        .padding(.bottom, 6)
    }

    private func compactPermissionStrip(_ blockedCount: Int) -> some View {
        Button {
            store.openSettings(tab: .permissions)
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "lock.fill")
                    .font(.system(size: 10))
                    .foregroundStyle(.orange)
                Text("\(blockedCount) browser\(blockedCount == 1 ? "" : "s") locked")
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(.primary)
                Spacer()
                Text("Permissions…")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.orange)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .background(Color.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 7))
            .overlay(
                RoundedRectangle(cornerRadius: 7)
                    .strokeBorder(Color.orange.opacity(0.24), lineWidth: 0.75)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 10)
        .padding(.bottom, 6)
        .help("Open Permissions window for Full Disk Access steps or manual profiles")
    }

    private func activeDefaultCard(_ profile: BrowserProfile) -> some View {
        HStack(spacing: 9) {
            Image(nsImage: store.icon(for: profile.appPath))
                .resizable()
                .interpolation(.high)
                .frame(width: 24, height: 24)

            VStack(alignment: .leading, spacing: 1) {
                Text("ACTIVE DEFAULT")
                    .font(.system(size: 8.5, weight: .bold))
                    .foregroundStyle(.secondary)
                Text(profile.summaryLabel)
                    .font(.system(size: 12.5, weight: .semibold))
                    .lineLimit(1)
                if let subtitle = profile.subtitle {
                    Text(subtitle)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }

            Spacer()

            Button {
                store.launch(profile)
            } label: {
                Image(systemName: "arrow.up.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.primary)
                    .frame(width: 26, height: 26)
                    .background(Color.accentColor.opacity(0.2), in: RoundedRectangle(cornerRadius: 6))
                    .overlay(
                        RoundedRectangle(cornerRadius: 6)
                            .strokeBorder(Color.accentColor.opacity(0.32), lineWidth: 0.75)
                    )
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Open \(profile.summaryLabel)")
            .help("Open \(profile.summaryLabel)")
        }
        .padding(8)
        .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 9))
        .overlay(
            RoundedRectangle(cornerRadius: 9)
                .strokeBorder(Color.primary.opacity(0.1), lineWidth: 0.75)
        )
        .padding(.horizontal, 10)
        .padding(.bottom, 6)
    }

    private var searchBar: some View {
        HStack(spacing: 6) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
                .font(.system(size: 11))
            TextField("Filter browsers or profiles...", text: $store.searchText)
                .textFieldStyle(.plain)
                .font(.system(size: 11.5))
            if !store.searchText.isEmpty {
                Button {
                    store.searchText = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                        .font(.system(size: 11))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Clear search")
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(Color.primary.opacity(0.07), in: RoundedRectangle(cornerRadius: 7))
        .overlay(
            RoundedRectangle(cornerRadius: 7)
                .strokeBorder(Color.primary.opacity(0.1), lineWidth: 0.75)
        )
        .padding(.horizontal, 10)
        .padding(.bottom, 7)
    }

    private var emptyStateView: some View {
        Text("No matching browsers or profiles")
            .font(.caption)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 20)
    }

    private func pinnedSection(_ profiles: [BrowserProfile]) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 4) {
                Image(systemName: "star.fill")
                    .font(.system(size: 9))
                    .foregroundStyle(.yellow)
                Text("PINNED")
                    .font(.system(size: 9.5, weight: .bold))
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 4)

            VStack(spacing: 2) {
                ForEach(profiles) { profile in
                    makeProfileRow(profile, icon: store.icon(for: profile.appPath), showBrowserPrefix: true)
                }
            }
        }
    }

    private func browserGroupSection(_ group: BrowserGroup) -> some View {
        let collapsed = store.isCollapsed(group)
        let containsActive = group.profiles.contains(where: { $0.id == store.selectedProfile?.id })

        return VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 5) {
                Button {
                    store.toggleCollapsed(group)
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: collapsed ? "chevron.right" : "chevron.down")
                            .font(.system(size: 8.5, weight: .bold))
                            .foregroundStyle(.tertiary)
                            .frame(width: 9)

                        Image(nsImage: store.icon(for: group.appPath))
                            .resizable()
                            .interpolation(.high)
                            .frame(width: 15, height: 15)

                        Text(group.browserName)
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(.secondary)

                        if group.profiles.count > 1 {
                            Text("\(group.profiles.count)")
                                .font(.system(size: 9.5, weight: .medium))
                                .foregroundStyle(.secondary)
                                .padding(.horizontal, 4)
                                .background(Color.primary.opacity(0.08), in: Capsule())
                        }

                        if collapsed && containsActive {
                            Circle()
                                .fill(Color.accentColor)
                                .frame(width: 5, height: 5)
                        }

                        Spacer(minLength: 4)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                if group.profileAccessDenied {
                    Button {
                        store.openSettings(tab: .permissions)
                    } label: {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 9.5))
                            .foregroundStyle(.orange)
                    }
                    .buttonStyle(.plain)
                    .help("Open Permissions window")
                }
            }
            .padding(.horizontal, 4)

            if !collapsed {
                VStack(spacing: 2) {
                    ForEach(group.profiles) { profile in
                        makeProfileRow(profile, icon: nil, showBrowserPrefix: false)
                    }
                }
            }
        }
    }

    private func makeProfileRow(_ profile: BrowserProfile, icon: NSImage?, showBrowserPrefix: Bool) -> some View {
        let rowID = showBrowserPrefix ? "pinned::\(profile.id)" : profile.id
        return ProfileRowView(
            profile: profile,
            icon: icon,
            showBrowserPrefix: showBrowserPrefix,
            isSelected: store.selectedProfile?.id == profile.id,
            isPinned: store.isPinned(profile),
            isHovered: store.hoveredProfileID == rowID,
            hasClipboardURL: store.hasClipboardWebURL,
            onHoverChange: { hovering in
                store.setHovered(rowID, isHovered: hovering)
            },
            onSelectDefault: { store.selectDefault(profile) },
            onLaunch: { store.launch(profile) },
            onOpenClipboard: { store.openClipboardURL(in: profile) },
            onTogglePin: { store.togglePin(profile) },
            onCopyID: { store.copyProfileID(profile) },
            onRevealInFinder: { store.revealInFinder(profile) }
        )
    }

    private var footerSection: some View {
        HStack(spacing: 8) {
            Button {
                store.openSettings(tab: .rules)
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "arrow.triangle.swap")
                        .font(.system(size: 10))
                    Text(rulesStore.enabledRuleCount > 0 ? "Rules (\(rulesStore.enabledRuleCount))" : "Rules")
                        .font(.caption)
                }
            }
            .buttonStyle(.plain)
            .foregroundStyle(.secondary)

            Spacer()

            Text("\(store.totalBrowserCount)B · \(store.totalProfileCount)P")
                .font(.caption2)
                .foregroundStyle(.tertiary)

            Button("Quit") {
                NSApplication.shared.terminate(nil)
            }
            .buttonStyle(.plain)
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }
}

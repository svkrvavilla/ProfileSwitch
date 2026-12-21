import AppKit
import SwiftUI

struct SettingsWindowView: View {
    @ObservedObject var store: BrowserStore
    @ObservedObject var rulesStore: RulesStore

    private var appVersion: String {
        let short = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0.0"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
        return "v\(short) (\(build))"
    }

    var body: some View {
        NavigationSplitView {
            List(SettingsTab.allCases, selection: Binding<SettingsTab?>(
                get: { store.selectedSettingsTab },
                set: { if let tab = $0 { store.selectedSettingsTab = tab } }
            )) { tab in
                HStack(spacing: 8) {
                    Image(systemName: tab.systemImage)
                        .frame(width: 18)
                    Text(tab.title)
                    Spacer()
                    if tab == .rules && rulesStore.enabledRuleCount > 0 {
                        Text("\(rulesStore.enabledRuleCount)")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 1)
                            .background(Color.primary.opacity(0.08), in: Capsule())
                    }
                    if tab == .permissions && !store.accessDeniedGroups.isEmpty {
                        Text("\(store.accessDeniedGroups.count)")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.orange)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 1)
                            .background(Color.orange.opacity(0.16), in: Capsule())
                    }
                }
                .tag(tab)
            }
            .listStyle(.sidebar)
            .navigationSplitViewColumnWidth(min: 170, ideal: 185, max: 210)
        } detail: {
            switch store.selectedSettingsTab {
            case .general:
                generalTab
            case .rules:
                RulesSettingsView(store: store, rulesStore: rulesStore)
            case .permissions:
                PermissionsSettingsView(store: store)
            }
        }
        .frame(minWidth: 680, minHeight: 480)
    }

    private var generalTab: some View {
        ScrollView(.vertical, showsIndicators: true) {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("General")
                        .font(.title3.weight(.semibold))
                    Text("Configure ProfileSwitch as your default link router and startup behavior.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                card(title: "DEFAULT BROWSER") {
                    HStack(spacing: 8) {
                        Circle()
                            .fill(store.isSystemDefault ? Color.green : Color.orange)
                            .frame(width: 9, height: 9)
                        Text(store.isSystemDefault ? "ProfileSwitch is your default web browser." : "ProfileSwitch is not set as your default browser yet.")
                            .font(.subheadline.weight(.medium))
                        Spacer()
                    }

                    if let active = store.selectedProfile {
                        HStack(spacing: 10) {
                            Image(nsImage: store.icon(for: active.appPath))
                                .resizable()
                                .interpolation(.high)
                                .frame(width: 24, height: 24)
                            VStack(alignment: .leading, spacing: 1) {
                                Text("Fallback when no rule matches: \(active.summaryLabel)")
                                    .font(.caption.weight(.medium))
                                Text("Change this anytime in one click from the menu bar popover.")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.top, 2)
                    }

                    HStack(spacing: 8) {
                        if !store.isSystemDefault {
                            Button("Set as Default Browser") {
                                store.setAsSystemDefault()
                            }
                            .buttonStyle(.borderedProminent)
                            .controlSize(.small)
                        }

                        Button("Open Desktop & Dock Settings") {
                            store.openDefaultBrowserSettings()
                        }
                        .controlSize(.small)
                    }
                }

                card(title: "STARTUP & MENU BAR") {
                    Toggle(isOn: Binding(
                        get: { store.launchAtLogin },
                        set: { store.setLaunchAtLogin($0) }
                    )) {
                        Text("Launch ProfileSwitch at login")
                            .font(.subheadline)
                    }
                    .toggleStyle(.switch)
                    .controlSize(.small)

                    Divider()

                    Toggle(isOn: Binding(
                        get: { store.showWholeAppBrowsers },
                        set: { store.setShowWholeAppBrowsers($0) }
                    )) {
                        VStack(alignment: .leading, spacing: 1) {
                            Text("Show whole-app browsers")
                                .font(.subheadline)
                            Text("Safari, Safari Technology Preview, Tor Browser, Orion, DuckDuckGo, SigmaOS")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .toggleStyle(.switch)
                    .controlSize(.small)
                }

                card(title: "ABOUT") {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("ProfileSwitch \(appVersion)")
                                .font(.subheadline.weight(.semibold))
                            Text("© 2026 Sai Vinay Kumar Reddy Vavilla · MIT License")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        if let siteURL = URL(string: "https://profileswitch.vavilla.net") {
                            Button("Website") {
                                NSWorkspace.shared.open(siteURL)
                            }
                            .controlSize(.small)
                        }
                        if let url = URL(string: "https://github.com/svkrvavilla/ProfileSwitch") {
                            Button("GitHub") {
                                NSWorkspace.shared.open(url)
                            }
                            .controlSize(.small)
                        }
                        Button("Quit ProfileSwitch") {
                            NSApplication.shared.terminate(nil)
                        }
                        .controlSize(.small)
                    }
                }
            }
            .padding(20)
        }
    }

    private func card<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(.secondary)
            content()
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.primary.opacity(0.04), in: RoundedRectangle(cornerRadius: 10))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .strokeBorder(Color.primary.opacity(0.09), lineWidth: 0.75)
        )
    }
}

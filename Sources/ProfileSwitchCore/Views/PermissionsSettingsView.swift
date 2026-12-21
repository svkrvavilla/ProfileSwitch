import SwiftUI

struct PermissionsSettingsView: View {
    @ObservedObject var store: BrowserStore

    var body: some View {
        ScrollView(.vertical, showsIndicators: true) {
            VStack(alignment: .leading, spacing: 16) {
                headerRow
                macOS27GuideCard
                browserStatusCard
                manualProfilesCard
            }
            .padding(20)
        }
    }

    private var headerRow: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("Permissions & Profiles")
                .font(.title3.weight(.semibold))
            Text("ProfileSwitch needs zero Accessibility permissions for Chromium and Firefox. macOS 27+ may require Full Disk Access to auto-read browser profile lists (including SafariTabs.db). Opening a specific named Safari profile optionally uses Automation (System Events).")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var macOS27GuideCard: some View {
        let blocked = store.accessDeniedGroups

        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: blocked.isEmpty ? "checkmark.shield.fill" : "lock.shield.fill")
                    .font(.system(size: 16))
                    .foregroundStyle(blocked.isEmpty ? Color.green : Color.orange)
                VStack(alignment: .leading, spacing: 1) {
                    Text(blocked.isEmpty ? "All discoverable browser folders are readable" : "Full Disk Access blocked for \(blocked.map(\.browserName).joined(separator: ", "))")
                        .font(.subheadline.weight(.semibold))
                    Text(blocked.isEmpty ? "No extra permissions are needed right now." : "What changed in macOS 27.3:")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }

            if !blocked.isEmpty {
                VStack(alignment: .leading, spacing: 5) {
                    bullet("1.", "Apple locked Chrome, Brave, Edge, and Firefox folders under ~/Library/Application Support/ and removed deep-linking to Privacy_AllFiles, so Open Privacy & Security lands on the root Privacy & Security page.")
                    bullet("2.", "In Full Disk Access, click + (or drag ProfileSwitch from Show App into the list). If an entry appears stuck or isn't listed after toggling, remove (−) and re-add (+).")
                    bullet("3.", "macOS 27.3 uses a multi-step prompt: pick Choose Folders (allow the browser paths below) or Bypass System Protections. Scroll down inside the sheet if the final confirm button is disabled.")
                    bullet("4.", "Click Relaunch below after enabling access — macOS only applies Full Disk Access to newly started processes.")
                }
            }

            HStack(spacing: 8) {
                Button("Open Privacy & Security") {
                    store.openFullDiskAccessSettings()
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)

                Button("Show App in Finder") {
                    store.revealSelfInFinder()
                }
                .controlSize(.small)

                Button("Refresh") {
                    store.refreshAll()
                }
                .controlSize(.small)

                Button("Relaunch") {
                    store.relaunchApp()
                }
                .controlSize(.small)

                Spacer()

                Button(store.diagnosticsCopied ? "Copied" : "Copy Diagnostics") {
                    store.copyDiagnostics()
                }
                .controlSize(.small)
            }
        }
        .padding(14)
        .background((blocked.isEmpty ? Color.green : Color.orange).opacity(0.08), in: RoundedRectangle(cornerRadius: 10))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .strokeBorder((blocked.isEmpty ? Color.green : Color.orange).opacity(0.24), lineWidth: 0.75)
        )
    }

    private func bullet(_ num: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 6) {
            Text(num)
                .font(.caption.weight(.bold))
                .foregroundStyle(.orange)
                .frame(width: 14, alignment: .leading)
            Text(text)
                .font(.caption)
                .foregroundStyle(.primary.opacity(0.88))
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var browserStatusCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("BROWSER ACCESS STATUS")
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(.secondary)

            ForEach(store.groups) { group in
                HStack(spacing: 10) {
                    Image(nsImage: store.icon(for: group.appPath))
                        .resizable()
                        .interpolation(.high)
                        .frame(width: 22, height: 22)

                    VStack(alignment: .leading, spacing: 1) {
                        HStack(spacing: 6) {
                            Text(group.browserName)
                                .font(.system(size: 13, weight: .medium))
                            Text(group.profileAccessDenied ? "Blocked" : (group.isWholeAppOnly ? "Whole-app" : "\(group.profiles.count) profile(s)"))
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(group.profileAccessDenied ? Color.orange : Color.secondary)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 1)
                                .background((group.profileAccessDenied ? Color.orange : Color.primary).opacity(0.1), in: Capsule())
                        }
                        if let path = group.supportFolderDisplayPath {
                            Text(path)
                                .font(.system(size: 10.5, design: .monospaced))
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                                .truncationMode(.middle)
                        }
                    }

                    Spacer()

                    if group.supportFolderURL != nil {
                        Button(store.copiedFeedbackKey == group.bundleID ? "Copied" : "Copy Path") {
                            store.copySupportFolderPath(for: group)
                        }
                        .controlSize(.mini)

                        Button("Reveal") {
                            store.revealSupportFolder(for: group)
                        }
                        .controlSize(.mini)
                    }
                }
                .padding(.vertical, 3)

                if group.id != store.groups.last?.id {
                    Divider()
                }
            }
        }
        .padding(14)
        .background(Color.primary.opacity(0.04), in: RoundedRectangle(cornerRadius: 10))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .strokeBorder(Color.primary.opacity(0.09), lineWidth: 0.75)
        )
    }

    private var manualProfilesCard: some View {
        DisclosureGroup("Advanced: Manual Profiles (Zero-Permission Fallback)") {
            VStack(alignment: .leading, spacing: 10) {
                Text("Launching Chromium (--profile-directory) or Firefox (-P) profiles does not need Full Disk Access. Only use this if you prefer not to grant Full Disk Access.")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                HStack(spacing: 8) {
                    Picker("Browser", selection: $store.manualBrowserBundleID) {
                        ForEach(store.profileCapableGroups) { group in
                            Text(group.browserName).tag(group.bundleID)
                        }
                    }
                    .labelsHidden()
                    .frame(width: 145)

                    TextField("Dir (e.g. Profile 1)", text: $store.manualProfileDir)
                        .textFieldStyle(.roundedBorder)
                        .frame(width: 135)

                    TextField("Name (e.g. Work)", text: $store.manualProfileName)
                        .textFieldStyle(.roundedBorder)

                    TextField("Email (optional)", text: $store.manualProfileSubtitle)
                        .textFieldStyle(.roundedBorder)

                    Button("Add") {
                        store.addManualProfile()
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
                    .disabled(store.manualBrowserBundleID.isEmpty || store.manualProfileDir.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }

                if !store.manualProfiles.isEmpty {
                    Divider()
                    ForEach(store.manualProfiles) { entry in
                        HStack(spacing: 8) {
                            Text(store.appName(forBundleID: entry.bundleID) ?? entry.bundleID)
                                .font(.caption.weight(.semibold))
                            Text("·")
                                .foregroundStyle(.tertiary)
                            Text(entry.displayName)
                                .font(.caption)
                            Text("(\(entry.profileDirectory))")
                                .font(.system(size: 10.5, design: .monospaced))
                                .foregroundStyle(.secondary)
                            Spacer()
                            Button {
                                store.removeManualProfile(entry)
                            } label: {
                                Image(systemName: "trash")
                                    .foregroundStyle(.red)
                            }
                            .buttonStyle(.borderless)
                            .help("Remove manual profile")
                        }
                    }
                }
            }
            .padding(.top, 8)
        }
        .font(.system(size: 11.5, weight: .semibold))
        .padding(14)
        .background(Color.primary.opacity(0.04), in: RoundedRectangle(cornerRadius: 10))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .strokeBorder(Color.primary.opacity(0.09), lineWidth: 0.75)
        )
    }
}

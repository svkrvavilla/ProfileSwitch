import AppKit
import Foundation

public enum BrowserDiscoveryService {
    public static func discoverAll(
        catalog: [BrowserSpec] = BrowserCatalog.knownBrowsers,
        selfBundleID: String? = Bundle.main.bundleIdentifier,
        selfBundleURL: URL = Bundle.main.bundleURL,
        applicationSupportURL: URL = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support")
    ) -> [BrowserGroup] {
        let selfStandardURL = selfBundleURL.standardizedFileURL
        var discovered: [BrowserGroup] = []

        for spec in catalog {
            guard spec.bundleID != selfBundleID,
                  let appURL = NSWorkspace.shared.urlForApplication(withBundleIdentifier: spec.bundleID),
                  appURL.standardizedFileURL != selfStandardURL else {
                continue
            }

            let outcome: ProfileDiscoveryOutcome
            switch spec.engine {
            case .chromium:
                outcome = ChromiumProfileReader.discover(
                    spec: spec,
                    appPath: appURL.path,
                    applicationSupportURL: applicationSupportURL
                )
            case .firefox:
                outcome = FirefoxProfileReader.discover(
                    spec: spec,
                    appPath: appURL.path,
                    applicationSupportURL: applicationSupportURL
                )
            case .safari:
                outcome = SafariProfileReader.discover(
                    spec: spec,
                    appPath: appURL.path
                )
            case .simple:
                outcome = ProfileDiscoveryOutcome(profiles: [], status: .ok)
            }

            let profiles = outcome.profiles.isEmpty
                ? [singleProfileFallback(spec: spec, appPath: appURL.path)]
                : outcome.profiles

            discovered.append(
                BrowserGroup(
                    bundleID: spec.bundleID,
                    browserName: spec.name,
                    appPath: appURL.path,
                    engine: spec.engine,
                    supportRelativePath: spec.supportRelativePath,
                    profiles: profiles,
                    status: outcome.status
                )
            )
        }

        return discovered
    }

    public static func singleProfileFallback(spec: BrowserSpec, appPath: String) -> BrowserProfile {
        BrowserProfile(
            id: "\(spec.bundleID)::app",
            browserName: spec.name,
            bundleID: spec.bundleID,
            appPath: appPath,
            profileName: spec.name,
            subtitle: nil,
            profileDirectory: nil,
            engine: .simple
        )
    }

    public static func diagnosticsReport(
        groups: [BrowserGroup],
        selectedProfileID: String?,
        isSystemDefault: Bool,
        launchAtLogin: Bool
    ) -> String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "dev"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "0"
        let osVersion = ProcessInfo.processInfo.operatingSystemVersionString

        var lines: [String] = [
            "ProfileSwitch Diagnostics",
            "Version: \(version) (\(build))",
            "Bundle ID: \(Bundle.main.bundleIdentifier ?? "unknown")",
            "App Path: \(Bundle.main.bundleURL.path)",
            "macOS: \(osVersion)",
            "System Default Router: \(isSystemDefault ? "yes" : "no")",
            "Launch at Login: \(launchAtLogin ? "yes" : "no")",
            "Selected Profile ID: \(selectedProfileID ?? "none")",
            "Discovered Browsers: \(groups.count)",
            "",
        ]

        for group in groups {
            let dirs = group.profiles.compactMap(\.profileDirectory)
            let countNote = group.isWholeAppOnly ? "whole-app" : "\(group.profiles.count) profile(s) [\(dirs.joined(separator: ", "))]"
            lines.append("- \(group.browserName) (\(group.bundleID), \(group.engine.rawValue)): \(countNote) — \(group.status.diagnosticLabel)")
        }

        return lines.joined(separator: "\n")
    }
}

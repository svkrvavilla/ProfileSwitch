import Foundation

public enum FirefoxProfileReader {
    private struct RawProfileEntry {
        var name: String?
        var isDefault: Bool = false
    }

    public static func discover(
        spec: BrowserSpec,
        appPath: String,
        applicationSupportURL: URL = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support")
    ) -> ProfileDiscoveryOutcome {
        guard let relPath = spec.supportRelativePath else {
            return ProfileDiscoveryOutcome(profiles: [], status: .notFound)
        }

        let iniURL = applicationSupportURL
            .appendingPathComponent(relPath)
            .appendingPathComponent("profiles.ini")

        let content: String
        do {
            content = try String(contentsOf: iniURL, encoding: .utf8)
        } catch {
            if ChromiumProfileReader.isPermissionDenied(error) {
                return ProfileDiscoveryOutcome(profiles: [], status: .accessDenied)
            }
            if ChromiumProfileReader.isFileNotFound(error) {
                return ProfileDiscoveryOutcome(profiles: [], status: .notFound)
            }
            return ProfileDiscoveryOutcome(profiles: [], status: .parseFailed(error.localizedDescription))
        }

        return parse(content: content, spec: spec, appPath: appPath)
    }

    public static func parse(content: String, spec: BrowserSpec, appPath: String) -> ProfileDiscoveryOutcome {
        var entries: [RawProfileEntry] = []
        var current: RawProfileEntry?

        func flushCurrent() {
            if let entry = current, let name = entry.name?.trimmingCharacters(in: .whitespacesAndNewlines), !name.isEmpty {
                entries.append(RawProfileEntry(name: name, isDefault: entry.isDefault))
            }
            current = nil
        }

        for line in content.components(separatedBy: .newlines) {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.isEmpty || trimmed.hasPrefix("#") || trimmed.hasPrefix(";") {
                continue
            }
            if trimmed.hasPrefix("[") && trimmed.hasSuffix("]") {
                flushCurrent()
                if trimmed.hasPrefix("[Profile") {
                    current = RawProfileEntry()
                }
                continue
            }
            guard current != nil else { continue }

            if trimmed.hasPrefix("Name=") {
                current?.name = String(trimmed.dropFirst("Name=".count))
            } else if trimmed.hasPrefix("Default=") {
                let value = String(trimmed.dropFirst("Default=".count)).trimmingCharacters(in: .whitespaces)
                current?.isDefault = (value == "1")
            }
        }
        flushCurrent()

        var seen = Set<String>()
        let uniqueEntries = entries.filter { entry in
            guard let name = entry.name else { return false }
            return seen.insert(name).inserted
        }

        let sortedEntries = uniqueEntries.sorted { lhs, rhs in
            if lhs.isDefault != rhs.isDefault {
                return lhs.isDefault
            }
            return (lhs.name ?? "").localizedStandardCompare(rhs.name ?? "") == .orderedAscending
        }

        let profiles = sortedEntries.compactMap { entry -> BrowserProfile? in
            guard let name = entry.name else { return nil }
            return BrowserProfile(
                id: "\(spec.bundleID)::\(name)",
                browserName: spec.name,
                bundleID: spec.bundleID,
                appPath: appPath,
                profileName: name,
                subtitle: nil,
                profileDirectory: name,
                engine: .firefox,
                isBrowserDefault: entry.isDefault
            )
        }

        return ProfileDiscoveryOutcome(profiles: profiles, status: profiles.isEmpty ? .notFound : .ok)
    }
}

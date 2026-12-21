import Foundation

public enum ChromiumProfileReader {
    public static func discover(
        spec: BrowserSpec,
        appPath: String,
        applicationSupportURL: URL = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support"),
        fileManager: FileManager = .default
    ) -> ProfileDiscoveryOutcome {
        guard let relPath = spec.supportRelativePath else {
            return ProfileDiscoveryOutcome(profiles: [], status: .notFound)
        }

        let browserSupportURL = applicationSupportURL.appendingPathComponent(relPath)
        let localStateURL = browserSupportURL.appendingPathComponent("Local State")

        let data: Data
        do {
            data = try Data(contentsOf: localStateURL)
        } catch {
            if isPermissionDenied(error) {
                return ProfileDiscoveryOutcome(profiles: [], status: .accessDenied)
            }
            if isFileNotFound(error) {
                return ProfileDiscoveryOutcome(profiles: [], status: .notFound)
            }
            return ProfileDiscoveryOutcome(profiles: [], status: .parseFailed(error.localizedDescription))
        }

        return parse(
            data: data,
            spec: spec,
            appPath: appPath,
            browserSupportURL: browserSupportURL,
            requireDirectoryExists: true,
            fileManager: fileManager
        )
    }

    public static func parse(
        data: Data,
        spec: BrowserSpec,
        appPath: String,
        browserSupportURL: URL,
        requireDirectoryExists: Bool = true,
        fileManager: FileManager = .default
    ) -> ProfileDiscoveryOutcome {
        let rootObject: Any
        do {
            rootObject = try JSONSerialization.jsonObject(with: data, options: [])
        } catch {
            return ProfileDiscoveryOutcome(profiles: [], status: .parseFailed("invalid JSON"))
        }

        guard let root = rootObject as? [String: Any],
              let profileSection = root["profile"] as? [String: Any],
              let infoCache = profileSection["info_cache"] as? [String: Any] else {
            return ProfileDiscoveryOutcome(profiles: [], status: .notFound)
        }

        let lastUsed = (profileSection["last_used"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
        let explicitOrder = (profileSection["profiles_order"] as? [Any])?.compactMap { $0 as? String } ?? []

        var seen = Set<String>()
        var orderedDirs: [String] = []
        for dir in explicitOrder where infoCache[dir] != nil && seen.insert(dir).inserted {
            orderedDirs.append(dir)
        }

        let remaining = infoCache.keys
            .filter { !seen.contains($0) }
            .sorted { lhs, rhs in
                if lhs == "Default" { return true }
                if rhs == "Default" { return false }
                return lhs.localizedStandardCompare(rhs) == .orderedAscending
            }
        orderedDirs.append(contentsOf: remaining)

        // Ensure "Default" sits first when profiles_order wasn't customized away from it.
        if explicitOrder.isEmpty, let defaultIndex = orderedDirs.firstIndex(of: "Default"), defaultIndex > 0 {
            orderedDirs.remove(at: defaultIndex)
            orderedDirs.insert("Default", at: 0)
        }

        var results: [BrowserProfile] = []
        for dir in orderedDirs {
            guard dir != "System Profile", dir != "Guest Profile",
                  let info = infoCache[dir] as? [String: Any] else {
                continue
            }

            if (info["is_omitted_from_profile_list"] as? Bool) == true {
                continue
            }
            if (info["is_ephemeral"] as? Bool) == true {
                continue
            }

            if requireDirectoryExists {
                let dirURL = browserSupportURL.appendingPathComponent(dir)
                guard fileManager.fileExists(atPath: dirURL.path) else {
                    continue
                }
            }

            let rawName = [
                info["name"] as? String,
                info["shortcut_name"] as? String,
                info["gaia_name"] as? String,
            ]
            .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .first { !$0.isEmpty } ?? dir

            let email = (info["user_name"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
            let subtitle = (email?.isEmpty == false && email != rawName) ? email : nil

            results.append(
                BrowserProfile(
                    id: "\(spec.bundleID)::\(dir)",
                    browserName: spec.name,
                    bundleID: spec.bundleID,
                    appPath: appPath,
                    profileName: rawName,
                    subtitle: subtitle,
                    profileDirectory: dir,
                    engine: .chromium,
                    isBrowserDefault: dir == lastUsed
                )
            )
        }

        return ProfileDiscoveryOutcome(profiles: results, status: results.isEmpty ? .notFound : .ok)
    }

    static func isPermissionDenied(_ error: Error) -> Bool {
        let nsError = error as NSError
        if nsError.domain == NSCocoaErrorDomain && nsError.code == NSFileReadNoPermissionError {
            return true
        }
        if nsError.domain == NSPOSIXErrorDomain && (nsError.code == Int(EPERM) || nsError.code == Int(EACCES)) {
            return true
        }
        if let underlying = nsError.userInfo[NSUnderlyingErrorKey] as? NSError {
            return isPermissionDenied(underlying)
        }
        return false
    }

    static func isFileNotFound(_ error: Error) -> Bool {
        let nsError = error as NSError
        if nsError.domain == NSCocoaErrorDomain &&
            (nsError.code == NSFileReadNoSuchFileError || nsError.code == NSFileNoSuchFileError) {
            return true
        }
        if nsError.domain == NSPOSIXErrorDomain && nsError.code == Int(ENOENT) {
            return true
        }
        if let underlying = nsError.userInfo[NSUnderlyingErrorKey] as? NSError {
            return isFileNotFound(underlying)
        }
        return false
    }
}

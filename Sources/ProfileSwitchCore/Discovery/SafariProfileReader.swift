import Foundation
import SQLite3

public enum SafariProfileReader {
    public struct RawSafariProfile: Equatable, Sendable {
        public let title: String
        public let externalUUID: String

        public init(title: String, externalUUID: String) {
            self.title = title
            self.externalUUID = externalUUID
        }
    }

    public static func containerSafariDirectory(
        bundleID: String,
        homeURL: URL = FileManager.default.homeDirectoryForCurrentUser
    ) -> URL {
        homeURL
            .appendingPathComponent("Library/Containers")
            .appendingPathComponent(bundleID)
            .appendingPathComponent("Data/Library/Safari")
    }

    public static func discover(
        spec: BrowserSpec,
        appPath: String,
        homeURL: URL = FileManager.default.homeDirectoryForCurrentUser
    ) -> ProfileDiscoveryOutcome {
        let safariDir = containerSafariDirectory(bundleID: spec.bundleID, homeURL: homeURL)
        let dbURL = safariDir.appendingPathComponent("SafariTabs.db")

        guard FileManager.default.fileExists(atPath: dbURL.path) else {
            return ProfileDiscoveryOutcome(profiles: [], status: .notFound)
        }

        // Probe read access first so TCC / EPERM maps cleanly to .accessDenied.
        do {
            let handle = try FileHandle(forReadingFrom: dbURL)
            try handle.close()
        } catch {
            if ChromiumProfileReader.isPermissionDenied(error) {
                return ProfileDiscoveryOutcome(profiles: [], status: .accessDenied)
            }
            if ChromiumProfileReader.isFileNotFound(error) {
                return ProfileDiscoveryOutcome(profiles: [], status: .notFound)
            }
            return ProfileDiscoveryOutcome(profiles: [], status: .parseFailed(error.localizedDescription))
        }

        var db: OpaquePointer?
        let openFlags = SQLITE_OPEN_READONLY | SQLITE_OPEN_NOMUTEX
        let openCode = sqlite3_open_v2(dbURL.path, &db, openFlags, nil)
        guard openCode == SQLITE_OK, let db else {
            let message = db.map { String(cString: sqlite3_errmsg($0)) } ?? "SQLite open failed (\(openCode))"
            if let db { sqlite3_close(db) }
            if openCode == SQLITE_PERM || openCode == SQLITE_AUTH {
                return ProfileDiscoveryOutcome(profiles: [], status: .accessDenied)
            }
            return ProfileDiscoveryOutcome(profiles: [], status: .parseFailed(message))
        }
        defer { sqlite3_close(db) }

        sqlite3_busy_timeout(db, 1000)

        let sql = "SELECT title, external_uuid FROM bookmarks WHERE type = 1 AND subtype = 2 ORDER BY id ASC;"
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK, let statement else {
            let message = String(cString: sqlite3_errmsg(db))
            return ProfileDiscoveryOutcome(profiles: [], status: .parseFailed(message))
        }
        defer { sqlite3_finalize(statement) }

        var rawRows: [RawSafariProfile] = []
        while sqlite3_step(statement) == SQLITE_ROW {
            let title = sqlite3_column_text(statement, 0).map { String(cString: $0) } ?? ""
            let uuid = sqlite3_column_text(statement, 1).map { String(cString: $0) } ?? ""
            guard !uuid.isEmpty else { continue }
            rawRows.append(RawSafariProfile(title: title, externalUUID: uuid))
        }

        return buildProfiles(from: rawRows, spec: spec, appPath: appPath)
    }

    public static func buildProfiles(
        from rows: [RawSafariProfile],
        spec: BrowserSpec,
        appPath: String
    ) -> ProfileDiscoveryOutcome {
        guard !rows.isEmpty else {
            return ProfileDiscoveryOutcome(profiles: [], status: .notFound)
        }

        var seen = Set<String>()
        let uniqueRows = rows.filter { seen.insert($0.externalUUID).inserted }

        // If Safari only has the lone unnamed DefaultProfile, keep the clean single whole-app entry.
        if uniqueRows.count == 1,
           uniqueRows[0].externalUUID == "DefaultProfile",
           uniqueRows[0].title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return ProfileDiscoveryOutcome(profiles: [], status: .ok)
        }

        let sorted = uniqueRows.sorted { lhs, rhs in
            let lDefault = lhs.externalUUID == "DefaultProfile"
            let rDefault = rhs.externalUUID == "DefaultProfile"
            if lDefault != rDefault { return lDefault }
            return lhs.title.localizedStandardCompare(rhs.title) == .orderedAscending
        }

        let profiles = sorted.map { row -> BrowserProfile in
            let trimmedTitle = row.title.trimmingCharacters(in: .whitespacesAndNewlines)
            let isDefault = row.externalUUID == "DefaultProfile"
            let displayName = !trimmedTitle.isEmpty
                ? trimmedTitle
                : (isDefault ? "Personal" : row.externalUUID)

            return BrowserProfile(
                id: "\(spec.bundleID)::\(row.externalUUID)",
                browserName: spec.name,
                bundleID: spec.bundleID,
                appPath: appPath,
                profileName: displayName,
                subtitle: isDefault ? "Default Safari profile" : nil,
                profileDirectory: row.externalUUID,
                engine: .safari,
                isBrowserDefault: isDefault
            )
        }

        return ProfileDiscoveryOutcome(profiles: profiles, status: .ok)
    }
}

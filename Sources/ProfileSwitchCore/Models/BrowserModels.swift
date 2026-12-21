import Foundation

public enum BrowserEngine: String, Codable, Sendable {
    case chromium
    case firefox
    case safari
    case simple
}

public struct BrowserSpec: Sendable, Hashable {
    public let name: String
    public let bundleID: String
    public let engine: BrowserEngine
    public let supportRelativePath: String?

    public init(name: String, bundleID: String, engine: BrowserEngine, supportRelativePath: String?) {
        self.name = name
        self.bundleID = bundleID
        self.engine = engine
        self.supportRelativePath = supportRelativePath
    }
}

public enum ProfileDiscoveryStatus: Equatable, Sendable {
    case ok
    case notFound
    case accessDenied
    case parseFailed(String)

    public var diagnosticLabel: String {
        switch self {
        case .ok:
            return "ok"
        case .notFound:
            return "no profile metadata found"
        case .accessDenied:
            return "access denied (Full Disk Access required)"
        case .parseFailed(let message):
            return "parse error: \(message)"
        }
    }
}

public struct ProfileDiscoveryOutcome: Sendable {
    public let profiles: [BrowserProfile]
    public let status: ProfileDiscoveryStatus

    public init(profiles: [BrowserProfile], status: ProfileDiscoveryStatus) {
        self.profiles = profiles
        self.status = status
    }
}

public struct BrowserProfile: Identifiable, Hashable, Codable, Sendable {
    public let id: String
    public let browserName: String
    public let bundleID: String
    public let appPath: String
    public let profileName: String
    public let subtitle: String?
    public let profileDirectory: String?
    public let engine: BrowserEngine
    public let isBrowserDefault: Bool
    public let isManual: Bool

    public init(
        id: String,
        browserName: String,
        bundleID: String,
        appPath: String,
        profileName: String,
        subtitle: String?,
        profileDirectory: String?,
        engine: BrowserEngine,
        isBrowserDefault: Bool = false,
        isManual: Bool = false
    ) {
        self.id = id
        self.browserName = browserName
        self.bundleID = bundleID
        self.appPath = appPath
        self.profileName = profileName
        self.subtitle = subtitle
        self.profileDirectory = profileDirectory
        self.engine = engine
        self.isBrowserDefault = isBrowserDefault
        self.isManual = isManual
    }

    public var displayTitle: String {
        profileDirectory == nil ? browserName : profileName
    }

    public var summaryLabel: String {
        profileDirectory == nil ? browserName : "\(browserName) · \(profileName)"
    }

    public var isSingleAppFallback: Bool {
        profileDirectory == nil
    }
}

public struct BrowserGroup: Identifiable, Sendable {
    public var id: String { bundleID }
    public let bundleID: String
    public let browserName: String
    public let appPath: String
    public let engine: BrowserEngine
    public let supportRelativePath: String?
    public let profiles: [BrowserProfile]
    public let status: ProfileDiscoveryStatus

    public init(
        bundleID: String,
        browserName: String,
        appPath: String,
        engine: BrowserEngine,
        supportRelativePath: String? = nil,
        profiles: [BrowserProfile],
        status: ProfileDiscoveryStatus
    ) {
        self.bundleID = bundleID
        self.browserName = browserName
        self.appPath = appPath
        self.engine = engine
        self.supportRelativePath = supportRelativePath
        self.profiles = profiles
        self.status = status
    }

    public var supportFolderDisplayPath: String? {
        if engine == .safari {
            return "~/Library/Containers/\(bundleID)/Data/Library/Safari"
        }
        guard let rel = supportRelativePath else { return nil }
        return "~/Library/Application Support/\(rel)"
    }

    public var supportFolderURL: URL? {
        if engine == .safari {
            return SafariProfileReader.containerSafariDirectory(bundleID: bundleID)
        }
        guard let rel = supportRelativePath else { return nil }
        return FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Application Support")
            .appendingPathComponent(rel)
    }

    public var profileAccessDenied: Bool {
        status == .accessDenied
    }

    public var isWholeAppOnly: Bool {
        profiles.count == 1 && profiles[0].isSingleAppFallback
    }
}

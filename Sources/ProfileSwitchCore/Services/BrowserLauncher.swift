import AppKit
import Foundation

public enum BrowserLauncher {
    public static func filterWebURLs(_ urls: [URL]) -> [URL] {
        urls.filter { url in
            guard let scheme = url.scheme?.lowercased() else { return false }
            return scheme == "http" || scheme == "https"
        }
    }

    public static func parseWebURL(from rawString: String?) -> URL? {
        guard let trimmed = rawString?.trimmingCharacters(in: .whitespacesAndNewlines),
              !trimmed.isEmpty,
              let url = URL(string: trimmed),
              let scheme = url.scheme?.lowercased(),
              scheme == "http" || scheme == "https",
              url.host?.isEmpty == false else {
            return nil
        }
        return url
    }

    public static func buildOpenArguments(for profile: BrowserProfile, urls: [URL] = []) -> [String]? {
        guard let profileDir = profile.profileDirectory, !profileDir.isEmpty else {
            return nil
        }

        var args = ["-n", "-a", profile.appPath, "--args"]
        switch profile.engine {
        case .chromium:
            args.append("--profile-directory=\(profileDir)")
        case .firefox:
            args.append(contentsOf: ["-P", profileDir])
        case .safari, .simple:
            return nil
        }

        if !urls.isEmpty {
            args.append(contentsOf: urls.map(\.absoluteString))
        }
        return args
    }

    public static func canLaunch(
        profile: BrowserProfile,
        selfBundleID: String? = Bundle.main.bundleIdentifier,
        selfBundleURL: URL = Bundle.main.bundleURL
    ) -> Bool {
        let targetURL = URL(fileURLWithPath: profile.appPath).standardizedFileURL
        guard profile.bundleID != selfBundleID,
              targetURL != selfBundleURL.standardizedFileURL else {
            return false
        }
        return true
    }

    public static func escapeAppleScriptString(_ raw: String) -> String {
        raw
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
    }

    public static func buildSafariAppleScript(
        bundleID: String,
        processName: String,
        profileName: String,
        urls: [URL]
    ) -> String {
        let escapedBundleID = escapeAppleScriptString(bundleID)
        let escapedProcess = escapeAppleScriptString(processName)
        let escapedMenuItem = escapeAppleScriptString("New \(profileName) Window")

        var script = """
        tell application id "\(escapedBundleID)"
            activate
        end tell
        delay 0.15
        tell application "System Events"
            tell process "\(escapedProcess)"
                set targetItem to "\(escapedMenuItem)"
                if exists menu item targetItem of menu "File" of menu bar 1 then
                    click menu item targetItem of menu "File" of menu bar 1
                else
                    click menu item targetItem of menu "New Window" of menu item "New Window" of menu "File" of menu bar 1
                end if
            end tell
        end tell
        """

        if !urls.isEmpty {
            let firstURL = escapeAppleScriptString(urls[0].absoluteString)
            script += """

            delay 0.35
            tell application id "\(escapedBundleID)"
                set URL of current tab of front window to "\(firstURL)"
            """
            for extra in urls.dropFirst() {
                let escapedURL = escapeAppleScriptString(extra.absoluteString)
                script += """

                    make new tab at end of tabs of front window with properties {URL:"\(escapedURL)"}
                """
            }
            script += "\nend tell"
        }

        return script
    }

    public static func launch(_ profile: BrowserProfile, urls: [URL] = []) {
        guard canLaunch(profile: profile) else { return }

        let appURL = URL(fileURLWithPath: profile.appPath)

        if profile.engine == .safari, profile.profileDirectory != nil {
            let processName = appURL.deletingPathExtension().lastPathComponent
            let script = buildSafariAppleScript(
                bundleID: profile.bundleID,
                processName: processName,
                profileName: profile.profileName,
                urls: urls
            )
            DispatchQueue.global(qos: .userInitiated).async {
                let process = Process()
                process.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
                process.arguments = ["-e", script]
                do {
                    try process.run()
                    process.waitUntilExit()
                    if process.terminationStatus == 0 {
                        return
                    }
                } catch {
                    // Fall through to NSWorkspace.
                }
                DispatchQueue.main.async {
                    openWithWorkspace(appURL: appURL, urls: urls)
                }
            }
            return
        }

        if let args = buildOpenArguments(for: profile, urls: urls) {
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/bin/open")
            process.arguments = args
            do {
                try process.run()
                return
            } catch {
                openWithWorkspace(appURL: appURL, urls: urls)
                return
            }
        }

        openWithWorkspace(appURL: appURL, urls: urls)
    }

    public static func revealInFinder(_ profile: BrowserProfile) {
        let appURL = URL(fileURLWithPath: profile.appPath)
        NSWorkspace.shared.activateFileViewerSelecting([appURL])
    }

    private static func openWithWorkspace(appURL: URL, urls: [URL]) {
        let config = NSWorkspace.OpenConfiguration()
        config.activates = true
        if urls.isEmpty {
            NSWorkspace.shared.openApplication(at: appURL, configuration: config)
        } else {
            NSWorkspace.shared.open(urls, withApplicationAt: appURL, configuration: config)
        }
    }
}

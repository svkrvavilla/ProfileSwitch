import AppKit
import Foundation
import ServiceManagement

public enum SystemIntegration {
    public static func isSystemDefaultBrowser(bundleURL: URL = Bundle.main.bundleURL) -> Bool {
        let selfURL = bundleURL.standardizedFileURL
        guard let httpURL = URL(string: "http://example.com"),
              let httpsURL = URL(string: "https://example.com"),
              let httpHandler = NSWorkspace.shared.urlForApplication(toOpen: httpURL),
              let httpsHandler = NSWorkspace.shared.urlForApplication(toOpen: httpsURL) else {
            return false
        }
        return httpHandler.standardizedFileURL == selfURL &&
            httpsHandler.standardizedFileURL == selfURL
    }

    public static func setAsSystemDefaultBrowser(completion: @escaping @Sendable (Bool) -> Void) {
        let appURL = Bundle.main.bundleURL
        NSWorkspace.shared.setDefaultApplication(at: appURL, toOpenURLsWithScheme: "http") { error in
            if error != nil {
                DispatchQueue.main.async {
                    openDefaultBrowserSettings()
                }
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
                completion(isSystemDefaultBrowser(bundleURL: appURL))
            }
        }
    }

    public static func openDefaultBrowserSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.Desktop-Settings.extension") {
            NSWorkspace.shared.open(url)
        }
    }

    public static func openFullDiskAccessSettings() {
        // On macOS 13–27.2 this opens Full Disk Access directly; on macOS 27.3+ Apple removed
        // the Privacy_AllFiles anchor, so System Settings opens the Privacy & Security root pane.
        let candidates = [
            "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension?Privacy_AllFiles",
            "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles",
            "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension",
        ]
        for raw in candidates {
            if let url = URL(string: raw), NSWorkspace.shared.open(url) {
                return
            }
        }
    }

    public static func revealSelfInFinder() {
        NSWorkspace.shared.activateFileViewerSelecting([Bundle.main.bundleURL])
    }

    public static func revealFolderInFinder(_ url: URL) {
        NSWorkspace.shared.activateFileViewerSelecting([url])
    }

    public static func relaunchApp() {
        let appPath = Bundle.main.bundleURL.path
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/sh")
        process.arguments = ["-c", "sleep 0.4; open \"\(appPath)\""]
        try? process.run()
        NSApplication.shared.terminate(nil)
    }

    public static var usesRestrictedDeepLinkOS: Bool {
        let v = ProcessInfo.processInfo.operatingSystemVersion
        return v.majorVersion > 27 || (v.majorVersion == 27 && v.minorVersion >= 3)
    }

    public static func isLaunchAtLoginEnabled() -> Bool {
        SMAppService.mainApp.status == .enabled
    }

    public static func setLaunchAtLogin(_ enabled: Bool) -> Bool {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            // Fails if launched outside a proper .app bundle.
        }
        return isLaunchAtLoginEnabled()
    }
}

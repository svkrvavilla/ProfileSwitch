import Foundation
import Testing
@testable import ProfileSwitchCore

struct BrowserLauncherTests {
    @Test func filterWebURLsAllowsOnlyHTTPAndHTTPS() {
        let urls = [
            URL(string: "https://example.com")!,
            URL(string: "HTTP://github.com")!,
            URL(string: "mailto:test@example.com")!,
            URL(string: "file:///tmp/test.html")!,
            URL(string: "custom://open")!,
        ]

        let filtered = BrowserLauncher.filterWebURLs(urls)
        #expect(filtered.map(\.absoluteString) == ["https://example.com", "HTTP://github.com"])
    }

    @Test func parseWebURLFromClipboardString() {
        #expect(
            BrowserLauncher.parseWebURL(from: "  https://github.com/svkrvavilla  ")?.absoluteString
                == "https://github.com/svkrvavilla"
        )
        #expect(BrowserLauncher.parseWebURL(from: "not a url") == nil)
        #expect(BrowserLauncher.parseWebURL(from: "ftp://example.com/file") == nil)
        #expect(BrowserLauncher.parseWebURL(from: "https://") == nil)
    }

    @Test func buildOpenArgumentsForChromiumAndFirefox() {
        let chromeProfile = BrowserProfile(
            id: "com.google.Chrome::Profile 1",
            browserName: "Google Chrome",
            bundleID: "com.google.Chrome",
            appPath: "/Applications/Google Chrome.app",
            profileName: "Work",
            subtitle: nil,
            profileDirectory: "Profile 1",
            engine: .chromium
        )
        #expect(
            BrowserLauncher.buildOpenArguments(for: chromeProfile, urls: [URL(string: "https://example.com")!])
                == ["-n", "-a", "/Applications/Google Chrome.app", "--args", "--profile-directory=Profile 1", "https://example.com"]
        )

        let firefoxProfile = BrowserProfile(
            id: "org.mozilla.firefox::Work",
            browserName: "Firefox",
            bundleID: "org.mozilla.firefox",
            appPath: "/Applications/Firefox.app",
            profileName: "Work",
            subtitle: nil,
            profileDirectory: "Work",
            engine: .firefox
        )
        #expect(
            BrowserLauncher.buildOpenArguments(for: firefoxProfile)
                == ["-n", "-a", "/Applications/Firefox.app", "--args", "-P", "Work"]
        )

        let safariProfile = BrowserProfile(
            id: "com.apple.Safari::app",
            browserName: "Safari",
            bundleID: "com.apple.Safari",
            appPath: "/Applications/Safari.app",
            profileName: "Safari",
            subtitle: nil,
            profileDirectory: nil,
            engine: .simple
        )
        #expect(BrowserLauncher.buildOpenArguments(for: safariProfile) == nil)
    }

    @Test func canLaunchGuardsAgainstSelfLoop() {
        let selfURL = URL(fileURLWithPath: "/Applications/ProfileSwitch.app")
        let sameID = BrowserProfile(
            id: "net.vavilla.profileswitch::app",
            browserName: "ProfileSwitch",
            bundleID: "net.vavilla.profileswitch",
            appPath: "/tmp/Other.app",
            profileName: "ProfileSwitch",
            subtitle: nil,
            profileDirectory: nil,
            engine: .simple
        )
        #expect(
            !BrowserLauncher.canLaunch(
                profile: sameID,
                selfBundleID: "net.vavilla.profileswitch",
                selfBundleURL: selfURL
            )
        )

        let samePath = BrowserProfile(
            id: "other::app",
            browserName: "Other",
            bundleID: "com.example.Other",
            appPath: "/Applications/ProfileSwitch.app",
            profileName: "Other",
            subtitle: nil,
            profileDirectory: nil,
            engine: .simple
        )
        #expect(
            !BrowserLauncher.canLaunch(
                profile: samePath,
                selfBundleID: "net.vavilla.profileswitch",
                selfBundleURL: selfURL
            )
        )
    }
}

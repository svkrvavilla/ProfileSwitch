import Foundation
import Testing
@testable import ProfileSwitchCore

struct SafariProfileReaderTests {
    private let safariSpec = BrowserSpec(
        name: "Safari",
        bundleID: "com.apple.Safari",
        engine: .safari,
        supportRelativePath: nil
    )

    @Test func singleUnnamedDefaultProfileStaysWholeApp() {
        let rows = [SafariProfileReader.RawSafariProfile(title: "", externalUUID: "DefaultProfile")]
        let outcome = SafariProfileReader.buildProfiles(
            from: rows,
            spec: safariSpec,
            appPath: "/System/Volumes/Preboot/Cryptexes/App/System/Applications/Safari.app"
        )
        #expect(outcome.status == .ok)
        #expect(outcome.profiles.isEmpty)
    }

    @Test func multipleProfilesSortDefaultFirstAndMapNames() {
        let rows = [
            SafariProfileReader.RawSafariProfile(title: "Work", externalUUID: "UUID-WORK"),
            SafariProfileReader.RawSafariProfile(title: "", externalUUID: "DefaultProfile"),
            SafariProfileReader.RawSafariProfile(title: "Research", externalUUID: "UUID-RES"),
            SafariProfileReader.RawSafariProfile(title: "Work", externalUUID: "UUID-WORK"),
        ]
        let outcome = SafariProfileReader.buildProfiles(
            from: rows,
            spec: safariSpec,
            appPath: "/System/Volumes/Preboot/Cryptexes/App/System/Applications/Safari.app"
        )
        #expect(outcome.status == .ok)
        #expect(outcome.profiles.map(\.profileName) == ["Personal", "Research", "Work"])
        #expect(outcome.profiles[0].profileDirectory == "DefaultProfile")
        #expect(outcome.profiles[0].isBrowserDefault)
        #expect(!outcome.profiles[1].isBrowserDefault)
    }

    @Test func buildsEscapedSafariAppleScript() {
        let script = BrowserLauncher.buildSafariAppleScript(
            bundleID: "com.apple.Safari",
            processName: "Safari",
            profileName: "My \"Work\" Profile",
            urls: [
                URL(string: "https://example.com/one")!,
                URL(string: "https://example.com/two")!,
            ]
        )
        #expect(script.contains("New My \\\"Work\\\" Profile Window"))
        #expect(script.contains("https://example.com/one"))
        #expect(script.contains("make new tab"))
        #expect(script.contains("https://example.com/two"))
    }
}

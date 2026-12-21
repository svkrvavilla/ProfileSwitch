import Testing
@testable import ProfileSwitchCore

struct FirefoxProfileReaderTests {
    private let firefoxSpec = BrowserSpec(
        name: "Firefox",
        bundleID: "org.mozilla.firefox",
        engine: .firefox,
        supportRelativePath: "Firefox"
    )

    @Test func parsesProfilesAndSortsDefaultFirst() {
        let ini = """
        # Comment line
        [Install2656FF1E876E9973]
        Default=Profiles/abc.work
        Name=ShouldBeIgnored

        [Profile1]
        Name=Personal
        IsRelative=1
        Path=Profiles/xyz.personal

        [Profile0]
        Name=Work
        IsRelative=1
        Path=Profiles/abc.work
        Default=1

        [General]
        StartWithLastProfile=1
        """

        let outcome = FirefoxProfileReader.parse(
            content: ini,
            spec: firefoxSpec,
            appPath: "/Applications/Firefox.app"
        )

        #expect(outcome.status == .ok)
        #expect(outcome.profiles.map(\.profileName) == ["Work", "Personal"])
        #expect(outcome.profiles[0].isBrowserDefault)
        #expect(!outcome.profiles[1].isBrowserDefault)
    }

    @Test func deduplicatesDuplicateProfileNames() {
        let ini = """
        [Profile0]
        Name=default
        Default=1

        [Profile1]
        Name=default
        """

        let outcome = FirefoxProfileReader.parse(
            content: ini,
            spec: firefoxSpec,
            appPath: "/Applications/Firefox.app"
        )

        #expect(outcome.profiles.count == 1)
    }
}

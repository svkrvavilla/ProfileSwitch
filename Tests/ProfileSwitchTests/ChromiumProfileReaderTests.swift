import Foundation
import Testing
@testable import ProfileSwitchCore

struct ChromiumProfileReaderTests {
    private let chromeSpec = BrowserSpec(
        name: "Google Chrome",
        bundleID: "com.google.Chrome",
        engine: .chromium,
        supportRelativePath: "Google/Chrome"
    )

    @Test func parsesValidProfilesAndFiltersHiddenOnes() {
        let json = """
        {
          "profile": {
            "last_used": "Profile 2",
            "profiles_order": ["Profile 2", "Default"],
            "info_cache": {
              "Default": {
                "name": "Personal",
                "user_name": "me@example.com",
                "is_ephemeral": false
              },
              "Profile 2": {
                "name": "",
                "shortcut_name": "Work",
                "gaia_name": "Work Account",
                "user_name": "work@company.com"
              },
              "Profile 3": {
                "name": "Hidden",
                "is_omitted_from_profile_list": true
              },
              "Profile 4": {
                "name": "Temp",
                "is_ephemeral": true
              },
              "System Profile": {
                "name": "System"
              },
              "Guest Profile": {
                "name": "Guest"
              }
            }
          }
        }
        """

        let outcome = ChromiumProfileReader.parse(
            data: Data(json.utf8),
            spec: chromeSpec,
            appPath: "/Applications/Google Chrome.app",
            browserSupportURL: URL(fileURLWithPath: "/tmp"),
            requireDirectoryExists: false
        )

        #expect(outcome.status == .ok)
        #expect(outcome.profiles.map(\.profileDirectory) == ["Profile 2", "Default"])
        #expect(outcome.profiles.map(\.profileName) == ["Work", "Personal"])
        #expect(outcome.profiles[0].subtitle == "work@company.com")
        #expect(outcome.profiles[0].isBrowserDefault)
        #expect(!outcome.profiles[1].isBrowserDefault)
    }

    @Test func toleratesUnexpectedFieldTypes() {
        let json = """
        {
          "profile": {
            "info_cache": {
              "Default": {
                "name": "Work",
                "is_ephemeral": "not-a-bool",
                "active_time": 123456789.5,
                "nested_unknown": { "a": [1, 2, 3] }
              },
              "Profile 1": {
                "name": ""
              }
            }
          }
        }
        """

        let outcome = ChromiumProfileReader.parse(
            data: Data(json.utf8),
            spec: chromeSpec,
            appPath: "/Applications/Google Chrome.app",
            browserSupportURL: URL(fileURLWithPath: "/tmp"),
            requireDirectoryExists: false
        )

        #expect(outcome.status == .ok)
        #expect(outcome.profiles.map(\.profileDirectory) == ["Default", "Profile 1"])
        #expect(outcome.profiles[0].profileName == "Work")
        #expect(outcome.profiles[1].profileName == "Profile 1")
    }

    @Test func returnsParseFailedForInvalidJSON() {
        let outcome = ChromiumProfileReader.parse(
            data: Data("{broken".utf8),
            spec: chromeSpec,
            appPath: "/Applications/Google Chrome.app",
            browserSupportURL: URL(fileURLWithPath: "/tmp"),
            requireDirectoryExists: false
        )

        if case .parseFailed = outcome.status {
            #expect(outcome.profiles.isEmpty)
        } else {
            Issue.record("Expected parseFailed, got \(outcome.status)")
        }
    }

    @Test func filtersOutMissingDirectoriesWhenRequired() throws {
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: tempDir.appendingPathComponent("Default"), withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let json = """
        {
          "profile": {
            "info_cache": {
              "Default": { "name": "Exists" },
              "Profile 9": { "name": "Deleted" }
            }
          }
        }
        """

        let outcome = ChromiumProfileReader.parse(
            data: Data(json.utf8),
            spec: chromeSpec,
            appPath: "/Applications/Google Chrome.app",
            browserSupportURL: tempDir,
            requireDirectoryExists: true
        )

        #expect(outcome.profiles.map(\.profileDirectory) == ["Default"])
    }
}

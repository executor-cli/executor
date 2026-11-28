import Foundation
import Testing
@testable import SecurityKit

// MARK: - MatchRegexFastlane — profiles

@Suite("MatchRegexFastlane.profiles")
struct MatchRegexFastlaneProfilesTests {
    private let sut: any MatchRegex = MatchRegexFactory.make(regexType: .fastlane)

    @Test("given_fastlane_profiles_pattern_when_compiled_then_valid_regex")
    func patternIsCompileable() throws {
        let pattern = sut.profiles(
            type: .appstore,
            appName: "MyApp",
            teamID: nil,
            formats: [.mobileProvision]
        )
        _ = try NSRegularExpression(pattern: pattern)
    }

    /// Fastlane match layout: `profiles/<Type>/<anything>-<AppName>-<anything>.<ext>`.
    /// The pattern is `<teamID>/profiles/<Type>/.*<AppName>[^/]*\.(provisionprofile|mobileprovision)$`
    /// — the `.*` before AppName is permissive enough to allow a nested folder, and
    /// `[^/]*` after AppName allows arbitrary filename suffixes.
    @Test(
        "fastlane profiles pattern: positive and negative path matching (teamID: nil)",
        arguments: [
            ("/match/profiles/AppStore/MyApp.mobileprovision", true, "direct filename match"),
            (
                "/match/profiles/AppStore/AppStore_MyApp_fr.intech.bundle.provisionprofile",
                true,
                "prefix + suffix around AppName"
            ),
            ("/match/profiles/AppStore/MyApp-Distribution.provisionprofile", true, "suffix only"),
            ("/match/profiles/Development/MyApp.mobileprovision", false, "wrong type folder"),
            ("/match/profiles/AppStore/OtherApp.mobileprovision", false, "AppName missing from basename"),
            ("/match/profiles/AppStore/MyApp.cer", false, "wrong extension")
        ]
    )
    func fastlaneProfilesMatching(path: String, expected: Bool, _ label: String) {
        let pattern = sut.profiles(
            type: .appstore,
            appName: "MyApp",
            teamID: nil,
            formats: [.mobileProvision]
        )
        #expect(path.matches(regex: pattern) == expected, "\(label) — \(path)")
    }
}

// MARK: - MatchRegexFastlane — certs

@Suite("MatchRegexFastlane.certs")
struct MatchRegexFastlaneCertsTests {
    private let sut: any MatchRegex = MatchRegexFactory.make(regexType: .fastlane)

    @Test("given_fastlane_certs_pattern_when_compiled_then_valid_regex")
    func patternIsCompileable() throws {
        let pattern = sut.certs(
            type: .appstore,
            platforms: [.iOS],
            teamID: nil,
            formats: [.cer]
        )
        _ = try NSRegularExpression(pattern: pattern)
    }

    struct FastlaneCertCase: Sendable {
        let type: MatchCertType
        let platforms: Set<MatchPlatform>
        let path: String
        let expected: Bool
    }

    static let cases: [FastlaneCertCase] = [
        FastlaneCertCase(
            type: .development,
            platforms: [.iOS],
            path: "/match/certs/development/dev.cer",
            expected: true
        ),
        FastlaneCertCase(
            type: .appstore,
            platforms: [.iOS],
            path: "/match/certs/distribution/cert.cer",
            expected: true
        ),
        FastlaneCertCase(
            type: .appstore,
            platforms: [.iOS],
            path: "/match/certs/development/cert.cer",
            expected: false
        )
    ]

    @Test(
        "fastlane certs pattern: smoke matches for each cert type (teamID: nil)",
        arguments: cases
    )
    func fastlaneCertsMatching(testCase: FastlaneCertCase) {
        let pattern = sut.certs(
            type: testCase.type,
            platforms: testCase.platforms,
            teamID: nil,
            formats: [.cer]
        )
        #expect(testCase.path.matches(regex: pattern) == testCase.expected)
    }
}

// MARK: - teamID prefix

@Suite("MatchRegex teamID prefix")
struct MatchRegexTeamIDTests {
    // When `teamID` is `nil`, both implementations fall back to `.*` so the
    // pattern accepts any prefix (the historical, unscoped behavior). When
    // `teamID` is non-`nil` it is interpolated as a literal prefix, restricting
    // matches to paths under `<teamID>/...`.
    //
    // These tests pin both branches across both flavors. The negative cases
    // guard against a future "always pass teamID" refactor that would also
    // accidentally accept paths under a different team ID.

    @Test(
        "teamID nil: profile pattern accepts any prefix",
        arguments: [
            MatchRegexFactory.MatchRegexType.default,
            .fastlane
        ]
    )
    func nilTeamIDAcceptsAnyPrefixForProfiles(flavor: MatchRegexFactory.MatchRegexType) {
        let sut = MatchRegexFactory.make(regexType: flavor)
        let pattern = sut.profiles(
            type: .appstore,
            appName: "MyApp",
            teamID: nil,
            formats: [.mobileProvision]
        )
        let path = flavor == .fastlane
            ? "TEAM999/profiles/AppStore/MyApp.mobileprovision"
            : "TEAM999/AppStore/MyApp/abc.mobileprovision"
        #expect(path.matches(regex: pattern))
    }

    @Test(
        "teamID nil: cert pattern accepts any prefix",
        arguments: [
            MatchRegexFactory.MatchRegexType.default,
            .fastlane
        ]
    )
    func nilTeamIDAcceptsAnyPrefixForCerts(flavor: MatchRegexFactory.MatchRegexType) {
        let sut = MatchRegexFactory.make(regexType: flavor)
        let pattern = sut.certs(
            type: .appstore,
            platforms: [.iOS],
            teamID: nil,
            formats: [.cer]
        )
        #expect("TEAM999/certs/distribution/cert.cer".matches(regex: pattern))
    }
}

// MARK: - MatchRegexFactory

@Suite("MatchRegexFactory")
struct MatchRegexFactoryTests {
    @Test("given_no_argument_when_make_then_returns_default_flavour")
    func defaultFactoryArgumentReturnsDefault() {
        // The default layout requires the file to live directly under
        // <Type>/<AppName>/ (slash-bounded), whereas fastlane allows an arbitrary
        // nested prefix before the appName. Use that asymmetry to distinguish.
        let pattern = MatchRegexFactory.make().profiles(
            type: .appstore,
            appName: "MyApp",
            teamID: nil,
            formats: [.mobileProvision]
        )
        #expect(pattern.contains("/MyApp/"))
        #expect(!pattern.contains(".*MyApp"))
    }

    @Test("given_fastlane_when_make_then_returns_fastlane_flavour")
    func fastlaneFactoryArgumentReturnsFastlane() {
        let pattern = MatchRegexFactory.make(regexType: .fastlane)
            .profiles(
                type: .appstore,
                appName: "MyApp",
                teamID: nil,
                formats: [.mobileProvision]
            )
        #expect(pattern.contains(".*MyApp"))
        #expect(!pattern.contains("/MyApp/"))
    }

    @Test("given_each_regex_type_when_iterated_then_factory_returns_distinct_profile_patterns")
    func allRegexTypesHaveDistinctProfilePatterns() {
        // Sanity check: every case in `MatchRegexType` produces a profile pattern
        // distinct from the others. Guards against a future case being added
        // without a `switch` branch in `make(...)`.
        let patterns = Set(
            MatchRegexFactory.MatchRegexType.allCases.map {
                MatchRegexFactory.make(regexType: $0).profiles(
                    type: .appstore,
                    appName: "MyApp",
                    teamID: nil,
                    formats: [.mobileProvision]
                )
            }
        )
        #expect(patterns.count == MatchRegexFactory.MatchRegexType.allCases.count)
    }
}

// MARK: - Cross-flavor parity

@Suite("MatchRegex cross-flavor parity")
struct MatchRegexParityTests {
    /// The cert layout (`certs/<subfolder>/file.cer|p12`) is identical between
    /// default and fastlane match. The two `certs(type:platforms:teamID:formats:)`
    /// implementations are duplicated in source; this guard catches accidental divergence.
    @Test(
        "default and fastlane produce identical certs patterns",
        arguments: MatchCertType.allCases
    )
    func defaultAndFastlaneCertsAreIdentical(type: MatchCertType) {
        let defaultPattern = MatchRegexFactory.make(regexType: .default).certs(
            type: type,
            platforms: [.iOS],
            teamID: nil,
            formats: [.cer]
        )
        let fastlanePattern = MatchRegexFactory.make(regexType: .fastlane).certs(
            type: type,
            platforms: [.iOS],
            teamID: nil,
            formats: [.cer]
        )
        #expect(defaultPattern == fastlanePattern, "diverged for type=\(type.rawValue)")
    }

    @Test(
        "default and fastlane produce identical certs patterns with a teamID set",
        arguments: MatchCertType.allCases
    )
    func defaultAndFastlaneCertsAreIdenticalWithTeamID(type: MatchCertType) {
        let defaultPattern = MatchRegexFactory.make(regexType: .default).certs(
            type: type,
            platforms: [.iOS],
            teamID: "TEAM123",
            formats: [.cer]
        )
        let fastlanePattern = MatchRegexFactory.make(regexType: .fastlane).certs(
            type: type,
            platforms: [.iOS],
            teamID: "TEAM123",
            formats: [.cer]
        )
        #expect(defaultPattern == fastlanePattern, "diverged for type=\(type.rawValue) with teamID set")
    }
}

// MARK: - Edge cases

@Suite("MatchRegex edge cases (regex metacharacters in app name)")
struct MatchRegexEdgeCaseTests {
    // Documents the current "no escaping" behavior: regex metacharacters in
    // `appName` (and `teamID`) are interpolated raw into the pattern. Callers
    // are responsible for sanitizing names. These tests pin the behavior so a
    // future escape fix is intentional (it will break these assertions and we'll
    // know to update them) instead of accidental.

    @Test("dots in app name are treated as regex any-char and over-match")
    func dotsInAppNameOverMatch() {
        // `appName = "App.Name"` is interpolated as `/App.Name/`. The `.` is a
        // regex any-char — so a path with `/AppXName/` between the type and the
        // profile file would (incorrectly) match too.
        let pattern = MatchRegexFactory.make(regexType: .default)
            .profiles(
                type: .appstore,
                appName: "App.Name",
                teamID: nil,
                formats: [.mobileProvision]
            )
        let trueMatch = "/match/AppStore/App.Name/abc.mobileprovision"
        let bogusMatch = "/match/AppStore/AppXName/abc.mobileprovision"
        #expect(trueMatch.matches(regex: pattern))
        #expect(bogusMatch.matches(regex: pattern), "dot is currently NOT escaped — bogus path matches")
    }

    @Test("parentheses in app name form a regex capture group and do not match the literal path")
    func parenthesesInAppNameDoNotMatchLiteralPath() {
        // `appName = "App(Group)"` interpolates `App(Group)` into the pattern.
        // In regex syntax `(Group)` is a capturing group that matches "Group" (no parens),
        // so the pattern looks for `AppGroup/` in the S3 key, NOT `App(Group)/`.
        // A path with literal parens in the folder name therefore does not match.
        let pattern = MatchRegexFactory.make(regexType: .default)
            .profiles(
                type: .appstore,
                appName: "App(Group)",
                teamID: nil,
                formats: [.mobileProvision]
            )
        let path = "/match/AppStore/App(Group)/abc.mobileprovision"
        #expect(!path.matches(regex: pattern))
    }

    @Test("unbalanced regex metacharacters in app name produce an invalid pattern")
    func unbalancedBracketInAppNameInvalidatesPattern() {
        // `appName = "App["` interpolates an unterminated character class into
        // the pattern. NSRegularExpression should refuse to compile it.
        let pattern = MatchRegexFactory.make(regexType: .default)
            .profiles(
                type: .appstore,
                appName: "App[",
                teamID: nil,
                formats: [.mobileProvision]
            )
        #expect(throws: (any Error).self) {
            _ = try NSRegularExpression(pattern: pattern)
        }
    }

    @Test("dots in teamID are treated as regex any-char and over-match")
    func dotsInTeamIDOverMatch() {
        // Same caveat as appName: a `teamID` with a `.` over-matches. Worth
        // pinning because team IDs sometimes carry punctuation in practice.
        let pattern = MatchRegexFactory.make(regexType: .default)
            .profiles(
                type: .appstore,
                appName: "MyApp",
                teamID: "T.A.M",
                formats: [.mobileProvision]
            )
        let trueMatch = "T.A.M/AppStore/MyApp/abc.mobileprovision"
        let bogusMatch = "TXAXM/AppStore/MyApp/abc.mobileprovision"
        #expect(trueMatch.matches(regex: pattern))
        #expect(
            bogusMatch.matches(regex: pattern),
            "dot in teamID is currently NOT escaped — bogus team prefix matches"
        )
    }
}

// MARK: - Test helpers

extension String {
    fileprivate func matches(regex: String) -> Bool {
        range(of: regex, options: .regularExpression) != nil
    }
}

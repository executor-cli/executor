import Foundation
import Path
import XCTest
@testable import SecurityKit

final class ProvisioningProfileTests: XCTestCase {
    // MARK: - Helpers

    private static func path(_ name: String = "abc.mobileprovision") -> AbsolutePath {
        (try? AbsolutePath(validating: "/tmp/Profiles/\(name)")) ?? .root
    }

    private static func plistData(
        uuid: String? = "11111111-2222-3333-4444-555555555555",
        name: String? = "Match Development com.example.app",
        team: [String]? = ["TEAM12345"],
        appIdentifier: String? = "TEAM12345.com.example.app",
        identifierKey: String = "application-identifier",
        expiration: Date? = Date(timeIntervalSinceNow: 60 * 60 * 24 * 30)
    ) throws -> Data {
        var dict: [String: Any] = [:]
        if let uuid {
            dict["UUID"] = uuid
        }
        if let name {
            dict["Name"] = name
        }
        if let team {
            dict["TeamIdentifier"] = team
        }
        if let appIdentifier {
            dict["Entitlements"] = [identifierKey: appIdentifier]
        }
        if let expiration {
            dict["ExpirationDate"] = expiration
        }
        return try PropertyListSerialization.data(fromPropertyList: dict, format: .xml, options: 0)
    }

    // MARK: - parse()

    func test_parse_extracts_uuid_name_team_appId_expiration() throws {
        // GIVEN
        let expiry = Date(timeIntervalSince1970: 2_000_000_000)
        let data = try Self.plistData(
            uuid: "AAAA-BBBB",
            name: "Test Profile",
            team: ["TEAMABCDEF"],
            appIdentifier: "TEAMABCDEF.com.foo.bar",
            expiration: expiry
        )

        // WHEN
        let profile = try ProvisioningProfile.parse(plistData: data, path: Self.path())

        // THEN
        XCTAssertEqual(profile.uuid, "AAAA-BBBB")
        XCTAssertEqual(profile.name, "Test Profile")
        XCTAssertEqual(profile.teamIdentifier, "TEAMABCDEF")
        XCTAssertEqual(profile.applicationIdentifier, "TEAMABCDEF.com.foo.bar")
        XCTAssertEqual(profile.expirationDate, expiry)
        XCTAssertEqual(profile.bundleIdentifier, "com.foo.bar")
    }

    func test_parse_accepts_macOS_application_identifier() throws {
        let data = try Self.plistData(identifierKey: "com.apple.application-identifier")
        let profile = try ProvisioningProfile.parse(plistData: data, path: Self.path("mac.provisionprofile"))

        XCTAssertEqual(profile.applicationIdentifier, "TEAM12345.com.example.app")
        XCTAssertTrue(profile.matches(bundleID: "com.example.app"))
        XCTAssertFalse(profile.matches(bundleID: "com.example.other"))
    }

    func test_parse_rejects_empty_macOS_application_identifier() throws {
        let data = try Self.plistData(appIdentifier: "", identifierKey: "com.apple.application-identifier")
        let path = Self.path("mac.provisionprofile")

        XCTAssertThrowsError(try ProvisioningProfile.parse(plistData: data, path: path)) { error in
            XCTAssertEqual(error as? ProvisioningProfileError, .missingFields(path))
        }
    }

    func test_parse_accepts_missing_team_and_expiration() throws {
        // GIVEN
        let data = try Self.plistData(team: nil, expiration: nil)

        // WHEN
        let profile = try ProvisioningProfile.parse(plistData: data, path: Self.path())

        // THEN
        XCTAssertNil(profile.teamIdentifier)
        XCTAssertNil(profile.expirationDate)
        XCTAssertFalse(profile.isExpired, "Profiles without an expiration are not expired")
    }

    func test_parse_throws_missingFields_when_application_identifier_absent() throws {
        // GIVEN
        let data = try Self.plistData(appIdentifier: nil)

        // WHEN / THEN
        XCTAssertThrowsError(
            try ProvisioningProfile.parse(plistData: data, path: Self.path())
        ) { error in
            XCTAssertEqual(error as? ProvisioningProfileError, .missingFields(Self.path()))
        }
    }

    func test_parse_throws_missingFields_when_uuid_absent() throws {
        // GIVEN
        let data = try Self.plistData(uuid: nil)

        // WHEN / THEN
        XCTAssertThrowsError(
            try ProvisioningProfile.parse(plistData: data, path: Self.path())
        ) { error in
            XCTAssertEqual(error as? ProvisioningProfileError, .missingFields(Self.path()))
        }
    }

    func test_parse_throws_invalidPlist_when_data_is_garbage() {
        // GIVEN
        let data = Data([0x00, 0xFF, 0x42, 0x13, 0x37])

        // WHEN / THEN
        XCTAssertThrowsError(
            try ProvisioningProfile.parse(plistData: data, path: Self.path())
        ) { error in
            XCTAssertEqual(error as? ProvisioningProfileError, .invalidPlist(Self.path()))
        }
    }

    // MARK: - bundleIdentifier

    func test_bundleIdentifier_strips_team_prefix() {
        let profile = Self.makeProfile(applicationIdentifier: "TEAMID.com.foo")
        XCTAssertEqual(profile.bundleIdentifier, "com.foo")
    }

    func test_bundleIdentifier_returns_raw_when_no_dot_present() {
        let profile = Self.makeProfile(applicationIdentifier: "weird-id-no-dot")
        XCTAssertEqual(profile.bundleIdentifier, "weird-id-no-dot")
    }

    // MARK: - matches(bundleID:)

    func test_matches_returns_true_for_exact_match() {
        let profile = Self.makeProfile(applicationIdentifier: "TEAM.com.example.app")
        XCTAssertTrue(profile.matches(bundleID: "com.example.app"))
        XCTAssertFalse(profile.matches(bundleID: "com.example"))
        XCTAssertFalse(profile.matches(bundleID: "com.example.app.extra"))
    }

    func test_matches_supports_wildcard_suffix() {
        let profile = Self.makeProfile(applicationIdentifier: "TEAM.com.example.*")
        XCTAssertTrue(profile.matches(bundleID: "com.example.foo"))
        XCTAssertTrue(profile.matches(bundleID: "com.example.bar.baz"))
        XCTAssertTrue(profile.matches(bundleID: "com.example"))
        XCTAssertFalse(profile.matches(bundleID: "com.other"))
        XCTAssertFalse(profile.matches(bundleID: "com.examples"))
    }

    // MARK: - isExpired

    func test_isExpired_true_for_past_date() {
        let profile = Self.makeProfile(expirationDate: Date(timeIntervalSinceNow: -1))
        XCTAssertTrue(profile.isExpired)
    }

    func test_isExpired_false_for_future_date() {
        let profile = Self.makeProfile(expirationDate: Date(timeIntervalSinceNow: 60))
        XCTAssertFalse(profile.isExpired)
    }

    func test_isExpired_false_when_expiration_is_nil() {
        let profile = Self.makeProfile(expirationDate: nil)
        XCTAssertFalse(profile.isExpired)
    }

    // MARK: - Local factory

    private static func makeProfile(
        applicationIdentifier: String = "TEAM.com.example.app",
        expirationDate: Date? = Date(timeIntervalSinceNow: 60)
    ) -> ProvisioningProfile {
        ProvisioningProfile(
            path: path(),
            uuid: "uuid",
            name: "name",
            teamIdentifier: "TEAM",
            applicationIdentifier: applicationIdentifier,
            expirationDate: expirationDate
        )
    }
}

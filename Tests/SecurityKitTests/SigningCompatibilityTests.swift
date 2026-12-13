import Foundation
import Path
import Testing
@testable import SecurityKit

@Suite("SigningCompatibility")
struct SigningCompatibilityTests {
    private let certA = Data([0x30, 0x01, 0xAA])
    private let certB = Data([0x30, 0x01, 0xBB])
    private let now = Date(timeIntervalSince1970: 1_000_000)

    @Test("given_profile_listing_a_signing_cert_when_check_then_passes")
    func compatibleProfile_passes() throws {
        let profile = try makeProfile(certificates: [certB, certA])

        try check(profile, certificates: [certA])
    }

    @Test("given_no_signing_identity_when_check_then_throws_noValidSigningIdentity")
    func noIdentity_throws() throws {
        let profile = try makeProfile(certificates: [certA])

        #expect(throws: SecurityError.noValidSigningIdentity) {
            try check(profile, certificates: [])
        }
    }

    @Test("given_profile_without_the_signing_cert_when_check_then_throws_mismatch")
    func mismatch_throws() throws {
        let profile = try makeProfile(certificates: [certB])

        #expect(throws: SecurityError.provisioningProfileCertificateMismatch(
            name: "Match AppStore com.example.app",
            path: "/tmp/Profiles/abc.mobileprovision"
        )) {
            try check(profile, certificates: [certA])
        }
    }

    @Test("given_expired_profile_when_check_then_throws_expired")
    func expired_throws() throws {
        let profile = try makeProfile(certificates: [certA], expiration: now.addingTimeInterval(-1))

        #expect(throws: SecurityError.expiredProvisioningProfile(
            name: "Match AppStore com.example.app",
            path: "/tmp/Profiles/abc.mobileprovision"
        )) {
            try check(profile, certificates: [certA])
        }
    }

    @Test("given_profile_plist_with_DeveloperCertificates_when_parse_then_exposes_der_bytes")
    func parse_readsDeveloperCertificates() throws {
        let plist: [String: Any] = [
            "UUID": "uuid",
            "Name": "name",
            "Entitlements": ["application-identifier": "TEAM.com.example.app"],
            "DeveloperCertificates": [certA, certB]
        ]
        let data = try PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0)

        let profile = try ProvisioningProfile.parse(
            plistData: data,
            path: AbsolutePath(validating: "/tmp/Profiles/abc.mobileprovision")
        )

        #expect(profile.developerCertificates == [certA, certB])
    }

    @Test("given_find_certificate_output_when_parse_then_maps_sha1_to_der")
    func parseCertificatesBySHA1_mapsHashToDER() {
        let output = """
        SHA-256 hash: F16A61BAAE42223746B62F203BE2A04BC608FFC08057DB35C6CAAF525A09386B
        SHA-1 hash: 2193178d9e0c89d4325a171a0335a68bafb1d58a
        -----BEGIN CERTIFICATE-----
        \(certA.base64EncodedString())
        -----END CERTIFICATE-----
        SHA-256 hash: 00
        SHA-1 hash: B90E377D39F0A8A6010BFFA6DDE8BE7798CFF80B
        -----BEGIN CERTIFICATE-----
        \(certB.base64EncodedString())
        -----END CERTIFICATE-----

        """

        let certificates = KeychainServicesDefault.parseCertificatesBySHA1(output)

        #expect(certificates == [
            "2193178D9E0C89D4325A171A0335A68BAFB1D58A": certA,
            "B90E377D39F0A8A6010BFFA6DDE8BE7798CFF80B": certB
        ])
    }

    @Test
    func emptyProfilesFail() {
        #expect(throws: SecurityError.missingProvisioningProfiles) {
            try SigningCompatibility.check(
                profiles: [], signingCertificates: [certA], bundleIdentifier: "com.example.app",
                teamIdentifier: "TEAM", type: .appstore, now: now
            )
        }
    }

    @Test
    func expirationExactlyNowFails() throws {
        let profile = try makeProfile(certificates: [certA], expiration: now)
        #expect(throws: SecurityError.expiredProvisioningProfile(
            name: profile.name,
            path: profile.path.pathString
        )) {
            try check(profile, certificates: [certA])
        }
    }

    @Test
    func missingExpirationFails() throws {
        let profile = try makeProfile(certificates: [certA], expiration: nil)
        #expect(throws: SecurityError.invalidProfile(
            name: profile.name,
            reason: "Missing expiration date."
        )) {
            try check(profile, certificates: [certA])
        }
    }

    @Test(arguments: [MatchCertType.development, .appstore])
    func appAndExtensionProfilesPassTogether(_ type: MatchCertType) throws {
        let profiles = try [
            "com.example.app", "com.example.app.share",
            "com.example.app.safari-extension", "com.example.app.watch.widget"
        ].map {
            try makeProfile(certificates: [certA], app: $0, distribution: type == .appstore)
        }
        try SigningCompatibility.check(
            profiles: profiles, signingCertificates: [certA], bundleIdentifier: "com.example.app",
            teamIdentifier: "TEAM", type: type, now: now
        )
    }

    @Test
    func extensionStillRequiresMatchingCertificate() throws {
        let profile = try makeProfile(certificates: [certB], app: "com.example.app.share")
        #expect(throws: SecurityError.provisioningProfileCertificateMismatch(
            name: profile.name, path: profile.path.pathString
        )) {
            try check(profile, certificates: [certA])
        }
    }

    @Test(arguments: [
        "com.example.other", "com.example.application.share", "com.example.app-share",
        "com.example.app.", "com.example.app..share", "com.example.app.share.",
        "com.example.app.share.*", "com.example.app.share/other"
    ])
    func wrongBundleWithSameCertificateFails(_ app: String) throws {
        let profile = try makeProfile(certificates: [certA], app: app)
        #expect(throws: SecurityError.invalidProfile(
            name: profile.name,
            reason: "Expected bundle com.example.app."
        )) {
            try check(profile, certificates: [certA])
        }
    }

    @Test(arguments: ["OTHER", nil] as [String?])
    func wrongOrMissingTeamFails(_ team: String?) throws {
        let profile = try makeProfile(certificates: [certA], team: team)
        #expect(throws: SecurityError.invalidProfile(name: profile.name, reason: "Expected team TEAM.")) {
            try check(profile, certificates: [certA])
        }
    }

    @Test
    func mixedTeamsFailEvenWithoutExplicitTeam() throws {
        let first = try makeProfile(certificates: [certA])
        let other = try makeProfile(certificates: [certA], team: "OTHER")
        #expect(throws: SecurityError.invalidProfile(name: other.name, reason: "Expected team TEAM.")) {
            try SigningCompatibility.check(
                profiles: [first, other], signingCertificates: [certA], bundleIdentifier: "com.example.app",
                teamIdentifier: nil, type: .appstore, now: now
            )
        }
    }

    @Test
    func deviceProfileFailsAppStoreCheck() throws {
        let profile = try makeProfile(certificates: [certA], distribution: false)
        #expect(throws: SecurityError.invalidProfile(
            name: profile.name,
            reason: "Expected App Store distribution."
        )) {
            try check(profile, certificates: [certA])
        }
    }

    private func check(_ profile: ProvisioningProfile, certificates: Set<Data>) throws {
        try SigningCompatibility.check(
            profiles: [profile], signingCertificates: certificates, bundleIdentifier: "com.example.app",
            teamIdentifier: "TEAM", type: .appstore, now: now
        )
    }

    private func makeProfile(
        certificates: [Data], expiration: Date? = .distantFuture, app: String = "com.example.app",
        team: String? = "TEAM", distribution: Bool = true
    ) throws -> ProvisioningProfile {
        try ProvisioningProfile(
            path: AbsolutePath(validating: "/tmp/Profiles/abc.mobileprovision"),
            uuid: "uuid",
            name: "Match AppStore com.example.app",
            teamIdentifier: team,
            applicationIdentifier: "TEAM.\(app)",
            expirationDate: expiration,
            developerCertificates: certificates,
            allowsAppStoreDistribution: distribution
        )
    }
}

import Foundation
import Path
import Testing
@testable import SecurityKit

@Suite("MatchInstallPrinter")
struct MatchInstallPrinterTests {
    @Test
    func given_empty_install_when_report_then_prints_none_sections() throws {
        // GIVEN
        let profiles = MatchInstalledProfiles(installed: [], replaced: [])
        let certificates = try MatchInstalledCertificates(
            keychain: AbsolutePath(validating: "/tmp/build.keychain-db"),
            imported: [],
            skipped: []
        )
        let captured = Captured()

        // WHEN
        MatchInstallPrinter.report(
            profiles: profiles,
            certificates: certificates,
            keychainContents: .empty,
            emit: captured.append
        )

        // THEN
        let output = captured.snapshot()
        #expect(output.contains("Install complete."))
        #expect(output.contains("Profiles installed (0):"))
        #expect(output.contains("Certificates imported (0) into /tmp/build.keychain-db:"))
        #expect(output.contains("Keychain now contains:"))
        #expect(output.contains("Matching identities (0 identities):"))
        #expect(output.contains("Valid identities only (0 identities):"))
        #expect(output.contains("Total: 0 artefacts installed this run."))
        // No "Replaced" / "Skipped" subsections when the lists are empty.
        #expect(!output.contains("Replaced"))
        #expect(!output.contains("Skipped"))
    }

    @Test
    func given_single_profile_and_cert_installed_when_report_then_uses_singular_artefact_label() throws {
        // GIVEN
        let profiles = try MatchInstalledProfiles(
            installed: [AbsolutePath(validating: "/var/profiles/match_AppStore_app.mobileprovision")],
            replaced: []
        )
        let certificates = try MatchInstalledCertificates(
            keychain: AbsolutePath(validating: "/tmp/build.keychain-db"),
            imported: [],
            skipped: []
        )
        let captured = Captured()

        // WHEN
        MatchInstallPrinter.report(
            profiles: profiles,
            certificates: certificates,
            keychainContents: .empty,
            emit: captured.append
        )

        // THEN
        let output = captured.snapshot()
        #expect(output.contains("Profiles installed (1):"))
        #expect(output.contains("  - match_AppStore_app.mobileprovision"))
        #expect(output.contains("    → /var/profiles/match_AppStore_app.mobileprovision"))
        #expect(output.contains("Total: 1 artefact installed this run."))
    }

    @Test
    func given_replaced_and_skipped_lists_when_report_then_renders_both_subsections() throws {
        // GIVEN
        let profiles = try MatchInstalledProfiles(
            installed: [AbsolutePath(validating: "/var/profiles/new.mobileprovision")],
            replaced: [AbsolutePath(validating: "/var/profiles/old.mobileprovision")]
        )
        let certificates = try MatchInstalledCertificates(
            keychain: AbsolutePath(validating: "/tmp/build.keychain-db"),
            imported: [AbsolutePath(validating: "/var/certs/new.p12")],
            skipped: [AbsolutePath(validating: "/var/certs/already.p12")]
        )
        let captured = Captured()

        // WHEN
        MatchInstallPrinter.report(
            profiles: profiles,
            certificates: certificates,
            keychainContents: .empty,
            emit: captured.append
        )

        // THEN
        let output = captured.snapshot()
        #expect(output.contains("Replaced (1):"))
        #expect(output.contains("    - old.mobileprovision"))
        #expect(output.contains("Skipped — already present (1):"))
        #expect(output.contains("    - already.p12"))
    }

    @Test
    func given_keychain_contents_when_report_then_formats_identities_like_find_identity_output() throws {
        // GIVEN
        let profiles = MatchInstalledProfiles(installed: [], replaced: [])
        let certificates = try MatchInstalledCertificates(
            keychain: AbsolutePath(validating: "/tmp/build.keychain-db"),
            imported: [],
            skipped: []
        )
        let identities = IdentityListing(
            matching: [
                Identity(
                    index: 1,
                    hash: "ABCDEF1234567890ABCDEF1234567890ABCDEF12",
                    name: "Apple Distribution: Acme (TEAM123456)"
                ),
                Identity(
                    index: 2,
                    hash: "FEDCBA0987654321FEDCBA0987654321FEDCBA09",
                    name: "Apple Development: Acme (TEAM123456)"
                )
            ],
            valid: [
                Identity(
                    index: 1,
                    hash: "ABCDEF1234567890ABCDEF1234567890ABCDEF12",
                    name: "Apple Distribution: Acme (TEAM123456)"
                )
            ]
        )
        let captured = Captured()

        // WHEN
        MatchInstallPrinter.report(
            profiles: profiles,
            certificates: certificates,
            keychainContents: identities,
            emit: captured.append
        )

        // THEN
        let output = captured.snapshot()
        #expect(output.contains("Keychain now contains:"))
        #expect(output.contains("Matching identities (2 identities):"))
        #expect(output.contains("Valid identities only (1 identity):"))
        #expect(
            output
                .contains(
                    #"    1) ABCDEF1234567890ABCDEF1234567890ABCDEF12  "Apple Distribution: Acme (TEAM123456)""#
                )
        )
        #expect(
            output
                .contains(
                    #"    2) FEDCBA0987654321FEDCBA0987654321FEDCBA09  "Apple Development: Acme (TEAM123456)""#
                )
        )
    }

    @Test
    func given_one_identity_when_report_then_uses_singular_identity_label() throws {
        // GIVEN
        let profiles = MatchInstalledProfiles(installed: [], replaced: [])
        let certificates = try MatchInstalledCertificates(
            keychain: AbsolutePath(validating: "/tmp/build.keychain-db"),
            imported: [],
            skipped: []
        )
        let identities = IdentityListing(
            matching: [Identity(index: 1, hash: "ABC", name: "Apple Distribution")]
        )
        let captured = Captured()

        // WHEN
        MatchInstallPrinter.report(
            profiles: profiles,
            certificates: certificates,
            keychainContents: identities,
            emit: captured.append
        )

        // THEN
        #expect(captured.snapshot().contains("Matching identities (1 identity):"))
    }

    @Test
    func given_snapshot_failed_flag_when_report_then_emits_failure_marker() throws {
        // GIVEN
        let profiles = MatchInstalledProfiles(installed: [], replaced: [])
        let certificates = try MatchInstalledCertificates(
            keychain: AbsolutePath(validating: "/tmp/build.keychain-db"),
            imported: [],
            skipped: []
        )
        let captured = Captured()

        // WHEN
        MatchInstallPrinter.report(
            profiles: profiles,
            certificates: certificates,
            keychainContents: .empty,
            keychainSnapshotFailed: true,
            emit: captured.append
        )

        // THEN
        let output = captured.snapshot()
        #expect(output
            .contains("Keychain now contains: (snapshot failed; re-run with --verbose for details)"))
        #expect(!output.contains("Keychain now contains (0"))
    }

    @Test
    func given_identity_list_when_format_then_matches_find_identity_line_shape() {
        // GIVEN
        let identity = Identity(index: 3, hash: "DEADBEEF", name: "Test Identity")

        // WHEN
        let lines = IdentityFormatter.format([identity])

        // THEN
        #expect(lines == [#"  3) DEADBEEF  "Test Identity""#])
    }
}

/// Thread-safe stdout captor for the injected `emit` closure. Marked `final class` so it can
/// be referenced from the `@Sendable` closure signature without snapshot-by-copy semantics
/// hiding appended lines from the assertion side.
private final class Captured: @unchecked Sendable {
    private var lines: [String] = []
    private let lock = NSLock()

    func append(_ line: String) {
        lock.lock()
        defer { lock.unlock() }
        lines.append(line)
    }

    func snapshot() -> String {
        lock.lock()
        defer { lock.unlock() }
        return lines.joined(separator: "\n")
    }
}

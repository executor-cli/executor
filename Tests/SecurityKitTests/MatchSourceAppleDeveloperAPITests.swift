#if os(macOS)
import AppleDeveloperAPI
import Foundation
import Path
import Testing
@testable import SecurityKit

private final class BundleArtifactsExporterStub: BundleArtifactsExporter, @unchecked Sendable {
    var receivedInvocations: [(
        bundleIdentifier: String,
        outputDirectory: URL,
        platforms: Set<Platform>,
        distributionKinds: Set<DistributionKind>
    )] = []
    var returnSummary: ArtifactExportSummary?
    var throwableError: Error?

    func exportArtifacts(
        forBundleIdentifier bundleIdentifier: String,
        to outputDirectory: URL,
        platforms: Set<Platform>,
        distributionKinds: Set<DistributionKind>
    ) async throws -> ArtifactExportSummary {
        if let throwableError {
            throw throwableError
        }
        receivedInvocations.append((bundleIdentifier, outputDirectory, platforms, distributionKinds))
        if let returnSummary {
            return returnSummary
        }
        return ArtifactExportSummary(
            bundleIdentifier: bundleIdentifier,
            profilesDirectory: outputDirectory.appendingPathComponent("\(bundleIdentifier)/profiles"),
            certificatesDirectory: outputDirectory.appendingPathComponent("\(bundleIdentifier)/certificates"),
            profileFiles: [],
            certificateFiles: []
        )
    }
}

struct MatchSourceAppleDeveloperAPITests {
    @Test
    func given_appstore_type_when_distribution_kinds_then_only_distribution() {
        // GIVEN / WHEN
        let kinds = MatchSourceAppleDeveloperAPI.distributionKinds(for: .appstore)

        // THEN
        #expect(kinds == [.distribution])
    }

    @Test
    func given_development_type_when_distribution_kinds_then_only_development() {
        // GIVEN / WHEN
        let kinds = MatchSourceAppleDeveloperAPI.distributionKinds(for: .development)

        // THEN
        #expect(kinds == [.development])
    }

    @Test
    func given_notary_type_when_distribution_kinds_then_distribution() {
        // GIVEN / WHEN / THEN
        #expect(MatchSourceAppleDeveloperAPI.distributionKinds(for: .notary) == [.distribution])
    }

    @Test
    func given_exporter_returning_profile_urls_when_fetch_profiles_then_returns_paths() async throws {
        // GIVEN
        let exporter = BundleArtifactsExporterStub()
        let directory = try AbsolutePath(validating: "/tmp/asc-test")
        let outputURL = URL(fileURLWithPath: directory.pathString, isDirectory: true)
        let profileURL = outputURL.appendingPathComponent("com.example/profiles/uuid.mobileprovision")
        exporter.returnSummary = ArtifactExportSummary(
            bundleIdentifier: "com.example",
            profilesDirectory: outputURL.appendingPathComponent("com.example/profiles"),
            certificatesDirectory: outputURL.appendingPathComponent("com.example/certificates"),
            profileFiles: [profileURL],
            certificateFiles: []
        )
        let sut = MatchSourceAppleDeveloperAPI(
            exporter: exporter,
            logger: NoopLoggerWrapper(),
            verbose: false
        )

        // WHEN
        let paths = try await sut.fetchProfiles(
            appName: "com.example",
            type: .appstore,
            into: directory,
            formats: [.mobileProvision]
        )

        // THEN
        #expect(exporter.receivedInvocations.count == 1)
        #expect(exporter.receivedInvocations.first?.bundleIdentifier == "com.example")
        #expect(exporter.receivedInvocations.first?.distributionKinds == [.distribution])
        #expect(paths.map(\.pathString) == [profileURL.path])
    }

    @Test
    func given_empty_profile_files_when_fetch_profiles_then_throws_emptyFile() async throws {
        // GIVEN
        let exporter = BundleArtifactsExporterStub() // default returnSummary has empty arrays
        let sut = MatchSourceAppleDeveloperAPI(
            exporter: exporter,
            logger: NoopLoggerWrapper(),
            verbose: false
        )

        // WHEN / THEN
        await #expect(throws: SecurityError.emptyFile) {
            _ = try await sut.fetchProfiles(
                appName: "com.example",
                type: .appstore,
                into: AbsolutePath(validating: "/tmp/asc-test"),
                formats: [.mobileProvision]
            )
        }
    }

    @Test
    func given_no_appName_when_fetch_certificates_then_throws_security_error() async throws {
        // GIVEN
        let sut = MatchSourceAppleDeveloperAPI(
            exporter: BundleArtifactsExporterStub(),
            logger: NoopLoggerWrapper(),
            verbose: false
        )

        // WHEN / THEN
        await #expect(throws: SecurityError.self) {
            _ = try await sut.fetchCertificates(
                appName: nil,
                type: .appstore,
                into: AbsolutePath(validating: "/tmp/asc-test"),
                platforms: [.iOS],
                formats: [.cer]
            )
        }
    }

    @Test
    func given_exporter_returning_cert_urls_when_fetch_certificates_then_returns_paths() async throws {
        // GIVEN
        let exporter = BundleArtifactsExporterStub()
        let directory = try AbsolutePath(validating: "/tmp/asc-test")
        let outputURL = URL(fileURLWithPath: directory.pathString, isDirectory: true)
        let certURL = outputURL.appendingPathComponent("com.example/certificates/abc.cer")
        exporter.returnSummary = ArtifactExportSummary(
            bundleIdentifier: "com.example",
            profilesDirectory: outputURL.appendingPathComponent("com.example/profiles"),
            certificatesDirectory: outputURL.appendingPathComponent("com.example/certificates"),
            profileFiles: [],
            certificateFiles: [certURL]
        )
        let sut = MatchSourceAppleDeveloperAPI(
            exporter: exporter,
            logger: NoopLoggerWrapper(),
            verbose: false
        )

        // WHEN
        let paths = try await sut.fetchCertificates(
            appName: "com.example",
            type: .development,
            into: directory,
            platforms: [.iOS],
            formats: [.cer]
        )

        // THEN
        #expect(exporter.receivedInvocations.first?.distributionKinds == [.development])
        #expect(paths.map(\.pathString) == [certURL.path])
    }
}
#endif

import Foundation
import Path
import Testing
@testable import SecurityKit

@Suite("MatchSourceNoop")
struct MatchSourceNoopTests {
    private let directory: AbsolutePath = .temporary

    @Test("given_fetch_certificates_when_called_then_throws_noopMatchSourceInvoked")
    func fetchCertificatesThrows() async throws {
        let source = MatchSourceFactory.makeNoop()

        await #expect(throws: SecurityError.noopMatchSourceInvoked) {
            _ = try await source.fetchCertificates(
                appName: "fr.example.app",
                type: .appstore,
                into: directory,
                platforms: [.iOS],
                formats: [.cer]
            )
        }
    }

    @Test("given_fetch_profiles_when_called_then_throws_noopMatchSourceInvoked")
    func fetchProfilesThrows() async throws {
        let source = MatchSourceFactory.makeNoop()

        await #expect(throws: SecurityError.noopMatchSourceInvoked) {
            _ = try await source.fetchProfiles(
                appName: "fr.example.app",
                type: .appstore,
                into: directory,
                formats: [.mobileProvision]
            )
        }
    }

    @Test("given_dry_run_certificates_when_called_then_throws_noopMatchSourceInvoked")
    func dryRunCertificatesThrows() async throws {
        let source = MatchSourceFactory.makeNoop()

        await #expect(throws: SecurityError.noopMatchSourceInvoked) {
            _ = try await source.dryRunCertificates(
                appName: "fr.example.app",
                type: .appstore,
                into: directory,
                platforms: [.iOS],
                formats: [.cer]
            )
        }
    }

    @Test("given_dry_run_profiles_when_called_then_throws_noopMatchSourceInvoked")
    func dryRunProfilesThrows() async throws {
        let source = MatchSourceFactory.makeNoop()

        await #expect(throws: SecurityError.noopMatchSourceInvoked) {
            _ = try await source.dryRunProfiles(
                appName: "fr.example.app",
                type: .appstore,
                into: directory,
                formats: [.mobileProvision]
            )
        }
    }

    @Test("given_factory_makeNoop_when_called_then_returns_noop_implementation")
    func factoryReturnsNoop() async throws {
        let source = MatchSourceFactory.makeNoop()

        await #expect(throws: SecurityError.noopMatchSourceInvoked) {
            _ = try await source.fetchCertificates(
                appName: nil,
                type: .development,
                into: directory,
                platforms: [.iOS],
                formats: [.cer]
            )
        }
    }
}

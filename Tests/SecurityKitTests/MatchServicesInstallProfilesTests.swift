import ExecutorCore
import Foundation
import Path
import XCTest
@testable import SecurityKit

final class MatchServicesInstallProfilesTests: XCTestCase {
    func test_given_fetch_returns_empty_when_install_profiles_then_returns_empty_report() async throws {
        // GIVEN
        let keychain = KeychainServicesMock()
        let source = MatchSourceMock()
        source.fetchProfilesReturnValue = []
        let sut = makeSUT(keychain: keychain, source: source)

        // WHEN
        let result = try await sut.installProfiles(
            "myapp",
            type: .development,
            directory: .temporary,
            formats: [.mobileProvision]
        )

        // THEN
        XCTAssertTrue(result.installed.isEmpty)
        XCTAssertTrue(result.replaced.isEmpty)
        XCTAssertEqual(source.fetchProfilesCallsCount, 1)
        XCTAssertEqual(source.fetchProfilesReceivedArguments?.appName, "myapp")
        XCTAssertEqual(source.fetchProfilesReceivedArguments?.type, .development)
    }

    func test_given_fetch_throws_when_install_profiles_then_propagates_error() async throws {
        // GIVEN
        struct StubError: Error, Equatable {}
        let keychain = KeychainServicesMock()
        let source = MatchSourceMock()
        source.fetchProfilesThrowableError = StubError()
        let sut = makeSUT(keychain: keychain, source: source)

        // WHEN / THEN
        do {
            _ = try await sut.installProfiles(
                "myapp",
                type: .appstore,
                directory: .temporary,
                formats: [.mobileProvision]
            )
            XCTFail("Expected StubError to propagate")
        } catch is StubError {
            // expected
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    // MARK: - Helpers

    private func makeSUT(
        keychain: KeychainServicesMock,
        source: MatchSourceMock
    ) -> any MatchServices {
        MatchServicesFactory.make(
            keychainService: keychain,
            matchSource: source,
            fileManager: FileManager.default,
            logger: NoopLoggerWrapper(),
            verbose: false,
            openSSL: OpenSSLServiceMock()
        )
    }
}

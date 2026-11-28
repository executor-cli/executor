import ExecutorCore
import Foundation
import Path
import XCTest
@testable import SecurityKit

final class MatchServicesInstallCertificatesTests: XCTestCase {
    // MARK: - Keychain resolution + unlock

    func test_installCertificates_uses_default_keychain_when_argument_is_nil() async throws {
        // GIVEN
        let keychain = KeychainServicesMock()
        keychain.defaultKeychainReturnValue = try AbsolutePath(validating: "/tmp/login.keychain-db")
        let source = MatchSourceMock()
        // Empty fetch result keeps the test focused on keychain resolution + unlock.
        source.fetchCertificatesReturnValue = []
        let sut = makeSUT(keychain: keychain, source: source)

        // WHEN
        try await sut.installCertificates(
            appName: "myapp",
            type: .development,
            directory: .temporary,
            keychain: nil,
            keychainPassword: "pw",
            p12Password: nil,

            platforms: [.iOS],

            formats: [.cer, .p12]
        )

        // THEN — resolveKeychainPath(nil) → default-keychain(.user) and the unlock targets
        // the basename-without-extension of the resolved path ("login" here).
        XCTAssertEqual(keychain.defaultKeychainCallsCount, 1)
        XCTAssertEqual(keychain.defaultKeychainReceivedInvocations, [.user])
        XCTAssertEqual(keychain.keychainPathCallsCount, 0)
        XCTAssertEqual(keychain.unlockKeychainCallsCount, 1)
        XCTAssertEqual(keychain.unlockKeychainReceivedArguments?.name, "login")
        XCTAssertEqual(keychain.unlockKeychainReceivedArguments?.password, "pw")
    }

    func test_installCertificates_uses_named_keychain_when_argument_provided() async throws {
        // GIVEN
        let keychain = KeychainServicesMock()
        keychain.keychainPathClosure = { name in
            (try? AbsolutePath(validating: "/tmp/\(name).keychain-db")) ?? .root
        }
        let source = MatchSourceMock()
        source.fetchCertificatesReturnValue = []
        let sut = makeSUT(keychain: keychain, source: source)

        // WHEN
        try await sut.installCertificates(
            appName: "myapp",
            type: .development,
            directory: .temporary,
            keychain: "build",
            keychainPassword: "pw",
            p12Password: nil,

            platforms: [.iOS],

            formats: [.cer, .p12]
        )

        // THEN — keychainPath("build") wins; default-keychain is never queried.
        XCTAssertEqual(keychain.keychainPathCallsCount, 1)
        XCTAssertEqual(keychain.keychainPathReceivedInvocations, ["build"])
        XCTAssertEqual(keychain.defaultKeychainCallsCount, 0)
        XCTAssertEqual(keychain.unlockKeychainCallsCount, 1)
        XCTAssertEqual(keychain.unlockKeychainReceivedArguments?.name, "build")
        XCTAssertEqual(keychain.unlockKeychainReceivedArguments?.password, "pw")
    }

    func test_installCertificates_propagates_unlock_error() async throws {
        // GIVEN
        let keychain = KeychainServicesMock()
        keychain.defaultKeychainReturnValue = try AbsolutePath(validating: "/tmp/login.keychain-db")
        struct StubError: Error, Equatable {}
        keychain.unlockKeychainThrowableError = StubError()
        let source = MatchSourceMock()
        source.fetchCertificatesReturnValue = []
        let sut = makeSUT(keychain: keychain, source: source)

        // WHEN / THEN
        do {
            try await sut.installCertificates(
                appName: "myapp",
                type: .development,
                directory: .temporary,
                keychain: nil,
                keychainPassword: "pw",
                p12Password: nil,

                platforms: [.iOS],

                formats: [.cer, .p12]
            )
            XCTFail("Expected StubError to propagate")
        } catch is StubError {
            // expected
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    // MARK: - Fetch arguments

    func test_installCertificates_forwards_fetch_arguments_to_source() async throws {
        // GIVEN
        let keychain = KeychainServicesMock()
        keychain.defaultKeychainReturnValue = try AbsolutePath(validating: "/tmp/login.keychain-db")
        let source = MatchSourceMock()
        source.fetchCertificatesReturnValue = []
        let sut = makeSUT(keychain: keychain, source: source)
        let directory = try AbsolutePath(validating: "/tmp/match-fixture-dir")

        // WHEN
        try await sut.installCertificates(
            appName: "myapp",
            type: .appstore,
            directory: directory,
            keychain: nil,
            keychainPassword: "pw",
            p12Password: nil,

            platforms: [.iOS],

            formats: [.cer, .p12]
        )

        // THEN
        XCTAssertEqual(source.fetchCertificatesCallsCount, 1)
        XCTAssertEqual(source.fetchCertificatesReceivedArguments?.appName, "myapp")
        XCTAssertEqual(source.fetchCertificatesReceivedArguments?.type, .appstore)
        XCTAssertEqual(source.fetchCertificatesReceivedArguments?.directory, directory)
    }

    // MARK: - Empty fetch

    func test_installCertificates_does_not_import_when_source_returns_empty() async throws {
        // GIVEN
        let keychain = KeychainServicesMock()
        keychain.defaultKeychainReturnValue = try AbsolutePath(validating: "/tmp/login.keychain-db")
        let source = MatchSourceMock()
        source.fetchCertificatesReturnValue = []
        let sut = makeSUT(keychain: keychain, source: source)

        // WHEN
        try await sut.installCertificates(
            appName: "myapp",
            type: .development,
            directory: .temporary,
            keychain: nil,
            keychainPassword: "pw",
            p12Password: nil,

            platforms: [.iOS],

            formats: [.cer, .p12]
        )

        // THEN
        XCTAssertEqual(keychain.importCertificateCallsCount, 0)
        XCTAssertEqual(keychain.importP12CallsCount, 0)
        XCTAssertEqual(keychain.findCertificateCallsCount, 0)
    }

    func test_given_empty_fetch_when_install_certificates_then_returns_empty_report_with_resolved_keychain(
    ) async throws {
        // GIVEN
        let keychain = KeychainServicesMock()
        let resolvedPath = try AbsolutePath(validating: "/tmp/build.keychain-db")
        keychain.keychainPathClosure = { _ in resolvedPath }
        let source = MatchSourceMock()
        source.fetchCertificatesReturnValue = []
        let sut = makeSUT(keychain: keychain, source: source)

        // WHEN
        let result = try await sut.installCertificates(
            appName: "myapp",
            type: .development,
            directory: .temporary,
            keychain: "build",
            keychainPassword: "pw",
            p12Password: nil,

            platforms: [.iOS],

            formats: [.cer, .p12]
        )

        // THEN
        XCTAssertEqual(result.keychain, resolvedPath)
        XCTAssertTrue(result.imported.isEmpty)
        XCTAssertTrue(result.skipped.isEmpty)
    }

    // MARK: - .p12 branch

    func test_installCertificates_throws_notFoundP12Password_when_p12_file_present_and_p12_password_missing(
    ) async throws {
        // GIVEN — fetch returns a single .p12 file, no p12Password supplied.
        // The guard inside the .p12 branch must fire before any import call.
        let keychain = KeychainServicesMock()
        keychain.defaultKeychainReturnValue = try AbsolutePath(validating: "/tmp/login.keychain-db")
        let source = MatchSourceMock()
        source.fetchCertificatesReturnValue = try [
            AbsolutePath(validating: "/tmp/match-fixture/certs/development/fake.p12")
        ]
        let sut = makeSUT(keychain: keychain, source: source)

        // WHEN / THEN
        do {
            try await sut.installCertificates(
                appName: "myapp",
                type: .development,
                directory: .temporary,
                keychain: nil,
                keychainPassword: "kcpw",
                p12Password: nil,

                platforms: [.iOS],

                formats: [.cer, .p12]
            )
            XCTFail("Expected SecurityError.notFoundP12Password")
        } catch let error as SecurityError {
            XCTAssertEqual(error, .notFoundP12Password)
        } catch {
            XCTFail("Unexpected error: \(error)")
        }

        // Guard fires before any keychain write — neither import variant runs.
        XCTAssertEqual(keychain.importP12CallsCount, 0)
        XCTAssertEqual(keychain.importCertificateCallsCount, 0)
    }

    func test_installCertificates_imports_p12_with_p12_password_distinct_from_keychain_password(
    ) async throws {
        // GIVEN — a stub .p12 path. The current flow imports directly without first extracting
        // the CN or running deleteCertificateAndIdentity (those steps are commented out in
        // `MatchServicesDefault.importP12ReplacingExisting`).
        let p12Path = try AbsolutePath(validating: "/tmp/match-fixture/certs/distribution/distribution.p12")
        let keychain = KeychainServicesMock()
        keychain.defaultKeychainReturnValue = try AbsolutePath(validating: "/tmp/login.keychain-db")
        let openSSL = OpenSSLServiceMock()

        let source = MatchSourceMock()
        source.fetchCertificatesReturnValue = [p12Path]
        let sut = makeSUT(keychain: keychain, source: source, openSSL: openSSL)

        // WHEN
        let result = try await sut.installCertificates(
            appName: "myapp",
            type: .development,
            directory: .temporary,
            keychain: nil,
            keychainPassword: "kcpw",
            p12Password: "p12pw",

            platforms: [.iOS],

            formats: [.cer, .p12]
        )

        // THEN — CN extraction + delete-then-reimport are intentionally disabled; assertions
        // pin this so a future re-enable is a conscious test update.
        XCTAssertEqual(openSSL.extractCommonNameFromP12CallsCount, 0)
        XCTAssertEqual(keychain.deleteCertificateAndIdentityCallsCount, 0)
        // importP12 is called with the .p12-specific password, NOT the keychain password.
        XCTAssertEqual(keychain.importP12CallsCount, 1)
        XCTAssertEqual(keychain.importP12ReceivedArguments?.file, p12Path)
        XCTAssertEqual(keychain.importP12ReceivedArguments?.p12Password, "p12pw")
        XCTAssertNotEqual(keychain.importP12ReceivedArguments?.p12Password, "kcpw")
        // .cer-only path must not fire for a .p12 file.
        XCTAssertEqual(keychain.importCertificateCallsCount, 0)
        // The successful import is recorded in the report.
        XCTAssertEqual(result.imported, [p12Path])
        // skipped is always empty under the current flow.
        XCTAssertTrue(result.skipped.isEmpty)
    }

    // MARK: - .cer branch

    func test_installCertificates_imports_cer_via_importCertificate_not_importP12() async throws {
        // GIVEN — a stub .cer path. CN extraction + deleteCertificateAndIdentity are commented
        // out in the implementation, so the .cer path should go straight to importCertificate.
        let cerPath = try AbsolutePath(validating: "/tmp/match-fixture/certs/development/development.cer")
        let keychain = KeychainServicesMock()
        keychain.defaultKeychainReturnValue = try AbsolutePath(validating: "/tmp/login.keychain-db")
        let openSSL = OpenSSLServiceMock()

        let source = MatchSourceMock()
        source.fetchCertificatesReturnValue = [cerPath]
        let sut = makeSUT(keychain: keychain, source: source, openSSL: openSSL)

        // WHEN
        try await sut.installCertificates(
            appName: "myapp",
            type: .development,
            directory: .temporary,
            keychain: nil,
            keychainPassword: "kcpw",
            p12Password: nil,

            platforms: [.iOS],

            formats: [.cer, .p12]
        )

        // THEN
        XCTAssertEqual(openSSL.extractCommonNameFromCerCallsCount, 0)
        XCTAssertEqual(keychain.deleteCertificateAndIdentityCallsCount, 0)
        XCTAssertEqual(keychain.importCertificateCallsCount, 1)
        XCTAssertEqual(keychain.importCertificateReceivedArguments?.file, cerPath)
        // .cer signing password reuses the keychain password — there is no separate cert password.
        XCTAssertEqual(keychain.importCertificateReceivedArguments?.password, "kcpw")
        XCTAssertEqual(keychain.importP12CallsCount, 0)
    }

    // MARK: - Ordering

    func test_installCertificates_processes_cer_before_p12_when_both_present() async throws {
        // GIVEN — fetch returns the files in the "wrong" order (.p12 first, then .cer).
        // The sort step inside installCertificates must reorder them so .cer is processed first
        // and .p12 lands the final identity (private key wins the keychain state).
        let cerPath = try AbsolutePath(validating: "/tmp/match-fixture/certs/distribution/cert.cer")
        let p12Path = try AbsolutePath(validating: "/tmp/match-fixture/certs/distribution/cert.p12")
        let keychain = KeychainServicesMock()
        keychain.defaultKeychainReturnValue = try AbsolutePath(validating: "/tmp/login.keychain-db")

        let source = MatchSourceMock()
        source.fetchCertificatesReturnValue = [p12Path, cerPath] // wrong order on purpose
        let sut = makeSUT(keychain: keychain, source: source)

        // WHEN
        try await sut.installCertificates(
            appName: "myapp",
            type: .appstore,
            directory: .temporary,
            keychain: nil,
            keychainPassword: "kcpw",
            p12Password: "p12pw",

            platforms: [.iOS],

            formats: [.cer, .p12]
        )

        // THEN — both imports fired exactly once, and the .cer's importCertificate arrived
        // BEFORE the .p12's importP12 in invocation order.
        XCTAssertEqual(keychain.importCertificateCallsCount, 1)
        XCTAssertEqual(keychain.importP12CallsCount, 1)
        XCTAssertEqual(keychain.importCertificateReceivedArguments?.file, cerPath)
        XCTAssertEqual(keychain.importP12ReceivedArguments?.file, p12Path)
        // deleteCertificateAndIdentity remains disabled in the current flow.
        XCTAssertEqual(keychain.deleteCertificateAndIdentityCallsCount, 0)
    }

    // MARK: - Apple partition list

    func test_installCertificates_applies_apple_partition_list_after_p12_import_into_named_keychain(
    ) async throws {
        // GIVEN — named keychain + a single .p12. The partition gate must be opened so
        // codesign can use the private key without prompting on first sign attempt.
        let p12Path = try AbsolutePath(validating: "/tmp/match-fixture/certs/distribution/dist.p12")
        let keychain = KeychainServicesMock()
        keychain.keychainPathClosure = { name in
            (try? AbsolutePath(validating: "/tmp/\(name).keychain-db")) ?? .root
        }
        let source = MatchSourceMock()
        source.fetchCertificatesReturnValue = [p12Path]
        let sut = makeSUT(keychain: keychain, source: source)

        // WHEN
        try await sut.installCertificates(
            appName: "myapp",
            type: .development,
            directory: .temporary,
            keychain: "build",
            keychainPassword: "kcpw",
            p12Password: "p12pw",

            platforms: [.iOS],

            formats: [.cer, .p12]
        )

        // THEN — partition list applied once with the keychain name and the keychain password
        // (NOT p12Password — those serve different access ACLs).
        XCTAssertEqual(keychain.setKeyPartitionListForAppleToolsCallsCount, 1)
        XCTAssertEqual(keychain.setKeyPartitionListForAppleToolsReceivedArguments?.keychain, "build")
        XCTAssertEqual(keychain.setKeyPartitionListForAppleToolsReceivedArguments?.password, "kcpw")
    }

    func test_installCertificates_does_not_apply_partition_list_when_only_cer_imported() async throws {
        // .cer has no private key — no partition gate to open. Skipping avoids unnecessary
        // mutation on the keychain.
        let cerPath = try AbsolutePath(validating: "/tmp/match-fixture/certs/development/dev.cer")
        let keychain = KeychainServicesMock()
        keychain.keychainPathClosure = { name in
            (try? AbsolutePath(validating: "/tmp/\(name).keychain-db")) ?? .root
        }
        let source = MatchSourceMock()
        source.fetchCertificatesReturnValue = [cerPath]
        let sut = makeSUT(keychain: keychain, source: source)

        try await sut.installCertificates(
            appName: "myapp",
            type: .development,
            directory: .temporary,
            keychain: "build",
            keychainPassword: "kcpw",
            p12Password: nil,

            platforms: [.iOS],

            formats: [.cer, .p12]
        )

        XCTAssertEqual(keychain.setKeyPartitionListForAppleToolsCallsCount, 0)
    }

    func test_installCertificates_does_not_apply_partition_list_when_default_keychain() async throws {
        // No `--keychain` → install into login. Setting the partition list on login is
        // out of scope for match install; user-managed.
        let p12Path = try AbsolutePath(validating: "/tmp/match-fixture/certs/distribution/dist.p12")
        let keychain = KeychainServicesMock()
        keychain.defaultKeychainReturnValue = try AbsolutePath(validating: "/tmp/login.keychain-db")
        let source = MatchSourceMock()
        source.fetchCertificatesReturnValue = [p12Path]
        let sut = makeSUT(keychain: keychain, source: source)

        try await sut.installCertificates(
            appName: "myapp",
            type: .development,
            directory: .temporary,
            keychain: nil,
            keychainPassword: "kcpw",
            p12Password: "p12pw",

            platforms: [.iOS],

            formats: [.cer, .p12]
        )

        XCTAssertEqual(keychain.setKeyPartitionListForAppleToolsCallsCount, 0)
    }

    // MARK: - Helpers

    private func makeSUT(
        keychain: KeychainServicesMock,
        source: MatchSourceMock,
        openSSL: OpenSSLServiceMock = OpenSSLServiceMock()
    ) -> any MatchServices {
        MatchServicesFactory.make(
            keychainService: keychain,
            matchSource: source,
            fileManager: FileManager.default,
            logger: NoopLoggerWrapper(),
            verbose: false,
            openSSL: openSSL
        )
    }
}

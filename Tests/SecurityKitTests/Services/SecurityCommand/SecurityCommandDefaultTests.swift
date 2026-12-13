import ExecutorCore
import Foundation
import Testing
@testable import SecurityKit

/// Tests for `SecurityCommandDefault`, the thin wrapper that resolves `security` and runs it
/// directly, one argument per token. Argument-assembly checks use a stubbed
/// `FileManagerProtocol` to drive the `searchPathForCLI` failure mode. Integration cases
/// run the real `security` binary and are skipped on Linux (no security).
@Suite("SecurityCommandDefault")
struct SecurityCommandDefaultTests {
    // MARK: - searchPathForCLI failure mode

    @Test("given_missing_security_binary_when_runSecurity_then_throws_pathForCLINotFound")
    func runSecurity_whenBinaryMissing_throwsPathForCLINotFound() async {
        // GIVEN
        let sut = SecurityCommandDefault(
            fileManager: CLILookupStub(),
            verbose: false
        )

        // WHEN / THEN
        await #expect {
            try await sut.runSecurity(using: ["list-keychains"])
        } throws: { error in
            guard case let FileManagerError.pathForCLINotFound(name) = error else {
                return false
            }

            return name == "security"
        }
    }

    @Test("given_missing_security_binary_when_runSecurityReturnString_then_throws_pathForCLINotFound")
    func runSecurityReturnString_whenBinaryMissing_throwsPathForCLINotFound() async {
        // GIVEN
        let sut = SecurityCommandDefault(
            fileManager: CLILookupStub(),
            verbose: false
        )

        // WHEN / THEN
        await #expect {
            _ = try await sut.runSecurityReturnString(using: ["list-keychains"])
        } throws: { error in
            guard case let FileManagerError.pathForCLINotFound(name) = error else {
                return false
            }

            return name == "security"
        }
    }

    @Test("given_missing_security_binary_when_runSecurityReturnStrings_then_throws_pathForCLINotFound")
    func runSecurityReturnStrings_whenBinaryMissing_throwsPathForCLINotFound() async {
        // GIVEN
        let sut = SecurityCommandDefault(
            fileManager: CLILookupStub(),
            verbose: false
        )

        // WHEN / THEN
        await #expect {
            _ = try await sut.runSecurityReturnStrings(using: ["list-keychains"])
        } throws: { error in
            guard case let FileManagerError.pathForCLINotFound(name) = error else {
                return false
            }

            return name == "security"
        }
    }

    @Test("given_stubbed_fileManager_when_runSecurity_then_searches_for_security_binary_by_name")
    func runSecurity_searchesForSecurityByName() async {
        // GIVEN — capture the exact name passed to pathForCLI so we lock the
        // contract: the wrapper resolves "security" specifically, not "/usr/bin/security"
        // or any hardcoded path.
        let fileManager = CLILookupStub()
        let sut = SecurityCommandDefault(fileManager: fileManager, verbose: false)

        // WHEN
        _ = try? await sut.runSecurity(using: [])

        // THEN
        #expect(fileManager.pathForCLINames == ["security"])
    }

    // MARK: - Real `/usr/bin/security` integration

    @Test(
        "given_real_security_binary_when_runSecurityReturnString_list_keychains_then_returns_non_empty_output"
    )
    func runSecurityReturnString_listKeychains_returnsOutput() async throws {
#if !os(Linux)
        // GIVEN
        let sut = SecurityCommandDefault(verbose: false)

        // WHEN — list-keychains is read-only and always prints at least the login
        // keychain on a standard macOS host.
        let output = try await sut.runSecurityReturnString(using: ["list-keychains", "-d", "user"])

        // THEN
        #expect(!output.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
#endif
    }

    @Test("given_real_security_binary_when_runSecurity_list_keychains_then_does_not_throw")
    func runSecurity_listKeychains_doesNotThrow() async throws {
#if !os(Linux)
        // GIVEN
        let sut = SecurityCommandDefault(verbose: false)

        // WHEN / THEN — Void-returning variant must complete cleanly for a benign query.
        try await sut.runSecurity(using: ["list-keychains", "-d", "user"])
#endif
    }

    @Test(
        "given_real_security_binary_when_runSecurityReturnStrings_list_keychains_then_returns_non_empty_array"
    )
    func runSecurityReturnStrings_listKeychains_returnsArray() async throws {
#if !os(Linux)
        // GIVEN
        let sut = SecurityCommandDefault(verbose: false)

        // WHEN
        let lines = try await sut.runSecurityReturnStrings(using: ["list-keychains", "-d", "user"])

        // THEN
        #expect(!lines.isEmpty)
#endif
    }
}

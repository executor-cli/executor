import Foundation
import Path
import Testing
@testable import SecurityKit

/// Real-openssl integration tests for `OpenSSLServiceDefault`. Shells out to
/// the real `openssl` binary, one argument per token; the suite stays skipped on Linux CI.
@Suite("OpenSSLServiceEncExtension — real openssl")
struct OpenSSLServiceEncExtensionTests {
    private let sut: any OpenSSLService = SecurityKitFactory.makeOpenSSLServiceEncExtension(
        logger: NoopLoggerWrapper(),
        openSSLCommand: SecurityKitFactory.makeOpenSSLCommand(logger: NoopLoggerWrapper()),
        verbose: false
    )

    @Test("given_cer_fixture_when_extract_common_name_then_returns_subject_cn")
    func extractCommonNameFromCer() async throws {
#if !os(Linux)
        // GIVEN
        let fixture = try makeCerFixture(commonName: "OpenSSL Service Test CN - Cer")
        defer { try? FileManager.default.removeItem(at: fixture.directory) }

        // WHEN
        let cn = try await sut.extractCommonName(fromCer: fixture.path)

        // THEN
        #expect(cn == "OpenSSL Service Test CN - Cer")
#endif
    }

    @Test("given_p12_fixture_when_extract_common_name_then_returns_subject_cn")
    func extractCommonNameFromP12() async throws {
#if !os(Linux)
        // GIVEN
        let fixture = try makeP12Fixture(
            commonName: "OpenSSL Service Test CN - P12",
            password: "p12pw"
        )
        defer { try? FileManager.default.removeItem(at: fixture.directory) }

        // WHEN
        let cn = try await sut.extractCommonName(fromP12: fixture.path, password: "p12pw")

        // THEN
        #expect(cn == "OpenSSL Service Test CN - P12")
#endif
    }

    @Test("given_arbitrary_file_when_encrypt_then_decrypt_then_roundtrip_preserves_bytes")
    func encryptDecryptRoundtrip() async throws {
#if !os(Linux)
        // GIVEN
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("openssl-service-roundtrip-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }

        let url = directory.appendingPathComponent("payload.bin")
        let plaintext = Data("the quick brown fox jumps over the lazy dog\n".utf8)
        try plaintext.write(to: url)
        let path = try AbsolutePath(validating: url.path)

        // WHEN — encrypt then decrypt in place
        try await sut.encryptFile(at: path, password: "rotate-me")
        let encrypt = directory.appendingPathComponent("payload.bin.enc")
        let ciphertext = try Data(contentsOf: encrypt)
        #expect(ciphertext != plaintext, "encrypt must alter the file bytes")
        let encryptPath = try AbsolutePath(validating: encrypt.path)
        try await sut.decryptFile(at: encryptPath, password: "rotate-me")

        // THEN — original bytes restored
        let recovered = try Data(contentsOf: url)
        #expect(recovered == plaintext)
#endif
    }

    // MARK: - Argument-assembly unit tests (mock-backed, run on every platform)

    @Test("encryptFile assembles aes-256-cbc pbkdf2 args with .enc sibling output")
    func encryptFile_passesExpectedArgumentsToOpenSSL() async throws {
        // GIVEN
        let openSSLCommand = OpenSSLCommandMock()
        let sut = SecurityKitFactory.makeOpenSSLServiceEncExtension(
            logger: NoopLoggerWrapper(),
            openSSLCommand: openSSLCommand,
            verbose: false
        )
        let file = try AbsolutePath(validating: "/tmp/payload.bin")

        // WHEN
        try await sut.encryptFile(at: file, password: "rotate-me")

        // THEN
        #expect(openSSLCommand.runOpenSSLUsingCallsCount == 1)
        let arguments = try #require(openSSLCommand.runOpenSSLUsingReceivedParameters)
        #expect(arguments.contains("enc"))
        #expect(arguments.contains("-aes-256-cbc"))
        #expect(arguments.contains("-pbkdf2"))
        #expect(arguments.contains("-a"))
        #expect(arguments.contains("-md"))
        #expect(arguments.contains("md5"))
        #expect(arguments.contains("-in"))
        #expect(arguments.contains("/tmp/payload.bin"))
        #expect(arguments.contains("-out"))
        #expect(arguments.contains("/tmp/payload.bin.enc"))
        #expect(arguments.contains("-pass"))
        #expect(arguments.contains("pass:rotate-me"))
    }

    @Test("decryptFile assembles aes-256-cbc decrypt args writing back to extension-stripped path")
    func decryptFile_passesExpectedArgumentsToOpenSSL() async throws {
        // GIVEN
        let openSSLCommand = OpenSSLCommandMock()
        let sut = SecurityKitFactory.makeOpenSSLServiceEncExtension(
            logger: NoopLoggerWrapper(),
            openSSLCommand: openSSLCommand,
            verbose: false
        )
        let encrypted = try AbsolutePath(validating: "/tmp/payload.bin.enc")

        // WHEN
        try await sut.decryptFile(at: encrypted, password: "rotate-me")

        // THEN
        #expect(openSSLCommand.runOpenSSLUsingCallsCount == 1)
        let arguments = try #require(openSSLCommand.runOpenSSLUsingReceivedParameters)
        #expect(arguments.contains("enc"))
        #expect(arguments.contains("-aes-256-cbc"))
        #expect(arguments.contains("-d"))
        #expect(arguments.contains("-pbkdf2"))
        #expect(arguments.contains("-in"))
        #expect(arguments.contains("/tmp/payload.bin.enc"))
        #expect(arguments.contains("-out"))
        #expect(arguments.contains("/tmp/payload.bin"))
        #expect(arguments.contains("-pass"))
        #expect(arguments.contains("pass:rotate-me"))
    }

    @Test("decryptFile rejects a path whose extension is not .enc")
    func decryptFile_givenNonEncExtension_shouldThrow() async throws {
        // GIVEN
        let openSSLCommand = OpenSSLCommandMock()
        let sut = SecurityKitFactory.makeOpenSSLServiceEncExtension(
            logger: NoopLoggerWrapper(),
            openSSLCommand: openSSLCommand,
            verbose: false
        )
        let path = try AbsolutePath(validating: "/tmp/payload.bin.txt")

        // WHEN / THEN
        await #expect(throws: AbsolutePathError.self) {
            try await sut.decryptFile(at: path, password: "rotate-me")
        }
        #expect(openSSLCommand.runOpenSSLUsingCallsCount == 0)
    }

    @Test("extractCommonName(fromCer:) forwards the propagated error when openssl fails")
    func extractCommonNameFromCer_whenOpenSSLThrows_propagatesError() async throws {
        // GIVEN
        let openSSLCommand = OpenSSLCommandMock()
        openSSLCommand.runOpenSSLUsingThrowableError = SecurityError.canNotReadNameFromPEM
        let sut = SecurityKitFactory.makeOpenSSLServiceEncExtension(
            logger: NoopLoggerWrapper(),
            openSSLCommand: openSSLCommand,
            verbose: false
        )
        let cer = try AbsolutePath(validating: "/tmp/cert.cer")

        // WHEN / THEN
        await #expect(throws: SecurityError.canNotReadNameFromPEM) {
            _ = try await sut.extractCommonName(fromCer: cer)
        }
    }

    @Test("extractCommonName(fromP12:) forwards the propagated error when openssl fails")
    func extractCommonNameFromP12_whenOpenSSLThrows_propagatesError() async throws {
        // GIVEN
        let openSSLCommand = OpenSSLCommandMock()
        openSSLCommand.runOpenSSLUsingThrowableError = SecurityError.canNotReadNameFromPEM
        let sut = SecurityKitFactory.makeOpenSSLServiceEncExtension(
            logger: NoopLoggerWrapper(),
            openSSLCommand: openSSLCommand,
            verbose: false
        )
        let p12 = try AbsolutePath(validating: "/tmp/archive.p12")

        // WHEN / THEN
        await #expect(throws: SecurityError.canNotReadNameFromPEM) {
            _ = try await sut.extractCommonName(fromP12: p12, password: "pw")
        }
    }

    // MARK: - Helpers

#if !os(Linux)
    /// Generates a self-signed certificate in DER (.cer) form at a unique temp path.
    private func makeCerFixture(commonName: String) throws -> Fixture {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("openssl-cer-fixture-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)

        let keyPath = directory.appendingPathComponent("key.pem").path
        let pemPath = directory.appendingPathComponent("cert.pem").path
        let cerPath = directory.appendingPathComponent("fixture.cer").path

        try runOpenSSL([
            "req", "-x509",
            "-newkey", "rsa:2048",
            "-keyout", keyPath,
            "-out", pemPath,
            "-days", "1",
            "-nodes",
            "-subj", "/CN=\(commonName)"
        ])
        try runOpenSSL([
            "x509",
            "-in", pemPath,
            "-out", cerPath,
            "-outform", "DER"
        ])
        return try Fixture(directory: directory, path: AbsolutePath(validating: cerPath))
    }

    /// Generates a self-signed cert + `.p12` archive at a unique temp path.
    private func makeP12Fixture(commonName: String, password: String) throws -> Fixture {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("openssl-p12-fixture-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)

        let keyPath = directory.appendingPathComponent("key.pem").path
        let certPath = directory.appendingPathComponent("cert.pem").path
        let p12Path = directory.appendingPathComponent("fixture.p12").path

        try runOpenSSL([
            "req", "-x509",
            "-newkey", "rsa:2048",
            "-keyout", keyPath,
            "-out", certPath,
            "-days", "1",
            "-nodes",
            "-subj", "/CN=\(commonName)"
        ])
        try runOpenSSL([
            "pkcs12", "-export",
            "-inkey", keyPath,
            "-in", certPath,
            "-name", commonName,
            "-password", "pass:\(password)",
            "-out", p12Path
        ])
        return try Fixture(directory: directory, path: AbsolutePath(validating: p12Path))
    }

    private struct Fixture {
        let directory: URL
        let path: AbsolutePath
    }

    private func runOpenSSL(_ arguments: [String]) throws {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/openssl")
        process.arguments = arguments
        process.standardOutput = Pipe()
        process.standardError = Pipe()
        try process.run()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else {
            throw NSError(
                domain: "OpenSSLServiceTests",
                code: Int(process.terminationStatus),
                userInfo: [NSLocalizedDescriptionKey: "openssl \(arguments.joined(separator: " ")) failed"]
            )
        }
    }
#endif
}

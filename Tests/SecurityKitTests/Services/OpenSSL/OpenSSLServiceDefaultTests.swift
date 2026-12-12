import Foundation
import Path
import Testing
@testable import SecurityKit

/// Real-openssl integration tests for `OpenSSLServiceDefault`. Shells out to
/// the real `openssl` binary, one argument per token; the suite stays skipped on Linux CI.
@Suite("OpenSSLServiceDefault — real openssl")
struct OpenSSLServiceDefaultTests {
    private let sut: any OpenSSLService = SecurityKitFactory.makeOpenSSLService(
        logger: NoopLoggerWrapper(),
        openSSLCommand: SecurityKitFactory.makeOpenSSLCommand(logger: NoopLoggerWrapper()),
        verbose: false
    )

    @Test("given_cer_fixture_when_extract_common_name_then_returns_subject_cn")
    func extractCommonNameFromCer() async throws {
#if !os(Linux)
        // GIVEN
        let fixture = try makeCerFixture(commonName: "OpenSSL Service Default CN - Cer")
        defer { try? FileManager.default.removeItem(at: fixture.directory) }

        // WHEN
        let cn = try await sut.extractCommonName(fromCer: fixture.path)

        // THEN
        #expect(cn == "OpenSSL Service Default CN - Cer")
#endif
    }

    @Test("given_p12_fixture_when_extract_common_name_then_returns_subject_cn")
    func extractCommonNameFromP12() async throws {
#if !os(Linux)
        // GIVEN
        let fixture = try makeP12Fixture(
            commonName: "OpenSSL Service Default CN - P12",
            password: "p12pw"
        )
        defer { try? FileManager.default.removeItem(at: fixture.directory) }

        // WHEN
        let cn = try await sut.extractCommonName(fromP12: fixture.path, password: "p12pw")

        // THEN
        #expect(cn == "OpenSSL Service Default CN - P12")
#endif
    }

    @Test("given_arbitrary_file_when_encrypt_then_decrypt_then_roundtrip_preserves_bytes")
    func encryptDecryptRoundtrip() async throws {
#if !os(Linux)
        // GIVEN
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("openssl-service-default-roundtrip-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }

        let url = directory.appendingPathComponent("payload.bin")
        let plaintext = Data("the quick brown fox jumps over the lazy dog\n".utf8)
        try plaintext.write(to: url)
        let path = try AbsolutePath(validating: url.path)

        // WHEN — encrypt swaps ciphertext into the same path, leaving no .backup sibling
        try await sut.encryptFile(at: path, password: "rotate-me")
        let ciphertext = try Data(contentsOf: url)
        #expect(ciphertext != plaintext, "encrypt must alter the file bytes")
        let encSibling = directory.appendingPathComponent("payload.bin.backup")
        #expect(
            !FileManager.default.fileExists(atPath: encSibling.path),
            "Default impl must not leave a .backup sibling on disk"
        )

        // WHEN — decrypt re-uses the same path, restoring the plaintext bytes
        try await sut.decryptFile(at: path, password: "rotate-me")

        // THEN
        let recovered = try Data(contentsOf: url)
        #expect(recovered == plaintext)
        #expect(!FileManager.default.fileExists(atPath: encSibling.path))
#endif
    }

    // MARK: - Argument-assembly unit tests (mock-backed, run on every platform)

    @Test("encryptFile assembles aes-256-cbc pbkdf2 args, writes via .backup, then swaps back")
    func encryptFile_passesExpectedArgumentsToOpenSSL() async throws {
#if !os(Linux)
        // GIVEN
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("openssl-default-encrypt-args-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }

        let plainURL = directory.appendingPathComponent("payload.bin")
        let encURL = directory.appendingPathComponent("payload.bin.backup")
        try Data("plain".utf8).write(to: plainURL)

        let openSSLCommand = OpenSSLCommandMock()
        // Simulate openssl by emitting a stand-in ciphertext to the .backup sibling so
        // the post-openssl swap (read/createFile/remove) has something to operate on.
        openSSLCommand.runOpenSSLUsingClosure = { _ in
            try Data("ciphertext".utf8).write(to: encURL)
        }

        let sut = SecurityKitFactory.makeOpenSSLService(
            logger: NoopLoggerWrapper(),
            openSSLCommand: openSSLCommand,
            verbose: false
        )
        let file = try AbsolutePath(validating: plainURL.path)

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
        #expect(arguments.contains("\(plainURL.path)"))
        #expect(arguments.contains("-out"))
        #expect(arguments.contains("\(encURL.path)"))
        #expect(arguments.contains("-pass"))
        #expect(arguments.contains("pass:rotate-me"))

        // Default impl's contract: ciphertext lands at the original path, .backup is removed.
        #expect(FileManager.default.fileExists(atPath: plainURL.path))
        #expect(!FileManager.default.fileExists(atPath: encURL.path))
        let swapped = try Data(contentsOf: plainURL)
        #expect(swapped == Data("ciphertext".utf8))
#endif
    }

    @Test("decryptFile stages ciphertext under .backup and assembles aes-256-cbc decrypt args")
    func decryptFile_passesExpectedArgumentsToOpenSSL() async throws {
#if !os(Linux)
        // GIVEN
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("openssl-default-decrypt-args-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }

        let plainURL = directory.appendingPathComponent("payload.bin")
        let encURL = directory.appendingPathComponent("payload.bin.backup")
        try Data("ciphertext".utf8).write(to: plainURL)

        let openSSLCommand = OpenSSLCommandMock()
        // Simulate openssl writing the recovered plaintext back to the original path
        // so the trailing `removeItem(.backup)` step finds a real file to clean up.
        openSSLCommand.runOpenSSLUsingClosure = { _ in
            try Data("plain".utf8).write(to: plainURL)
        }

        let sut = SecurityKitFactory.makeOpenSSLService(
            logger: NoopLoggerWrapper(),
            openSSLCommand: openSSLCommand,
            verbose: false
        )
        let file = try AbsolutePath(validating: plainURL.path)

        // WHEN
        try await sut.decryptFile(at: file, password: "rotate-me")

        // THEN
        #expect(openSSLCommand.runOpenSSLUsingCallsCount == 1)
        let arguments = try #require(openSSLCommand.runOpenSSLUsingReceivedParameters)
        #expect(arguments.contains("enc"))
        #expect(arguments.contains("-aes-256-cbc"))
        #expect(arguments.contains("-d"))
        #expect(arguments.contains("-pbkdf2"))
        #expect(arguments.contains("-a"))
        #expect(arguments.contains("-md"))
        #expect(arguments.contains("md5"))
        #expect(arguments.contains("-in"))
        #expect(arguments.contains("\(encURL.path)"))
        #expect(arguments.contains("-out"))
        #expect(arguments.contains("\(plainURL.path)"))
        #expect(arguments.contains("-pass"))
        #expect(arguments.contains("pass:rotate-me"))

        // Default impl's contract: plaintext lives at original path, no .backup sibling left.
        #expect(FileManager.default.fileExists(atPath: plainURL.path))
        #expect(!FileManager.default.fileExists(atPath: encURL.path))
        let recovered = try Data(contentsOf: plainURL)
        #expect(recovered == Data("plain".utf8))
#endif
    }

    @Test("decryptFile keeps the ciphertext when openssl fails (wrong password)")
    func decryptFile_restoresCiphertextOnFailure() async throws {
#if !os(Linux)
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("openssl-default-decrypt-failure-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }

        let plainURL = directory.appendingPathComponent("payload.bin")
        let encURL = directory.appendingPathComponent("payload.bin.backup")
        try Data("ciphertext".utf8).write(to: plainURL)

        struct BadDecrypt: Error {}
        let openSSLCommand = OpenSSLCommandMock()
        // openssl creates the -out file before failing on a wrong password.
        openSSLCommand.runOpenSSLUsingClosure = { _ in
            try Data().write(to: plainURL)
            throw BadDecrypt()
        }
        let sut = SecurityKitFactory.makeOpenSSLService(
            logger: NoopLoggerWrapper(),
            openSSLCommand: openSSLCommand,
            verbose: false
        )

        await #expect(throws: BadDecrypt.self) {
            try await sut.decryptFile(at: AbsolutePath(validating: plainURL.path), password: "wrong")
        }
        #expect(try Data(contentsOf: plainURL) == Data("ciphertext".utf8))
        #expect(!FileManager.default.fileExists(atPath: encURL.path))
#endif
    }

    @Test
    func inspectSigningP12RejectsWrongPasswordAndMissingKey() async throws {
        let fixture = try makeP12Fixture(commonName: "Signing fixture", password: "fixture pass")
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let cert = try await sut.signingCertificate(at: fixture.path, password: "fixture pass")
        #expect(!cert.isEmpty)
        await #expect(throws: SecurityError.invalidSigningAsset("fixture.p12")) {
            try await sut.signingCertificate(at: fixture.path, password: "wrong")
        }
        try runOpenSSL([
            "pkcs12", "-export", "-nokeys", "-in", fixture.directory.appendingPathComponent("cert.pem").path,
            "-password", "pass:fixture", "-out", fixture.path.pathString
        ])
        await #expect(throws: SecurityError.invalidSigningAsset("fixture.p12")) {
            try await sut.signingCertificate(at: fixture.path, password: "fixture")
        }
    }

    // MARK: - isEncrypted(at:)

    @Test("given_file_just_encrypted_when_isEncrypted_then_returns_true")
    func isEncrypted_afterEncrypt_returnsTrue() async throws {
#if !os(Linux)
        // GIVEN
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("openssl-default-isencrypted-true-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }

        let url = directory.appendingPathComponent("payload.bin")
        try Data("hello world\n".utf8).write(to: url)
        let path = try AbsolutePath(validating: url.path)
        try await sut.encryptFile(at: path, password: "rotate-me")

        // WHEN / THEN
        #expect(sut.isEncrypted(at: path))
#endif
    }

    @Test("given_plaintext_file_when_isEncrypted_then_returns_false")
    func isEncrypted_plaintext_returnsFalse() throws {
#if !os(Linux)
        // GIVEN
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("openssl-default-isencrypted-plain-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }

        let url = directory.appendingPathComponent("payload.txt")
        try Data("the quick brown fox\n".utf8).write(to: url)
        let path = try AbsolutePath(validating: url.path)

        // WHEN / THEN
        #expect(sut.isEncrypted(at: path) == false)
#endif
    }

    @Test("given_file_shorter_than_header_when_isEncrypted_then_returns_false")
    func isEncrypted_shortFile_returnsFalse() throws {
#if !os(Linux)
        // GIVEN
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("openssl-default-isencrypted-short-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }

        let url = directory.appendingPathComponent("tiny.bin")
        try Data("U2Fs".utf8).write(to: url)
        let path = try AbsolutePath(validating: url.path)

        // WHEN / THEN
        #expect(sut.isEncrypted(at: path) == false)
#endif
    }

    @Test("given_missing_file_when_isEncrypted_then_returns_false")
    func isEncrypted_missingFile_returnsFalse() throws {
#if !os(Linux)
        // GIVEN
        let path = try AbsolutePath(
            validating: "/tmp/openssl-default-isencrypted-missing-\(UUID().uuidString).bin"
        )

        // WHEN / THEN
        #expect(sut.isEncrypted(at: path) == false)
#endif
    }

    @Test("given_file_after_encrypt_then_decrypt_when_isEncrypted_then_returns_false")
    func isEncrypted_afterRoundtrip_returnsFalse() async throws {
#if !os(Linux)
        // GIVEN
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("openssl-default-isencrypted-roundtrip-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }

        let url = directory.appendingPathComponent("payload.bin")
        try Data("the quick brown fox\n".utf8).write(to: url)
        let path = try AbsolutePath(validating: url.path)

        try await sut.encryptFile(at: path, password: "rotate-me")
        try await sut.decryptFile(at: path, password: "rotate-me")

        // WHEN / THEN
        #expect(sut.isEncrypted(at: path) == false)
#endif
    }

    @Test("extractCommonName(fromCer:) forwards the propagated error when openssl fails")
    func extractCommonNameFromCer_whenOpenSSLThrows_propagatesError() async throws {
        // GIVEN
        let openSSLCommand = OpenSSLCommandMock()
        openSSLCommand.runOpenSSLUsingThrowableError = SecurityError.canNotReadNameFromPEM
        let sut = SecurityKitFactory.makeOpenSSLService(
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
        let sut = SecurityKitFactory.makeOpenSSLService(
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
            .appendingPathComponent("openssl-default-cer-fixture-\(UUID().uuidString)")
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
            .appendingPathComponent("openssl-default-p12-fixture-\(UUID().uuidString)")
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
                domain: "OpenSSLServiceDefaultTests",
                code: Int(process.terminationStatus),
                userInfo: [NSLocalizedDescriptionKey: "openssl \(arguments.joined(separator: " ")) failed"]
            )
        }
    }
#endif
}

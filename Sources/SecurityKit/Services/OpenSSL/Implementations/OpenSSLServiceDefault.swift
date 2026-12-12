import CommandLineKit
import ExecutorCore
import Foundation
import LoggingKitWrapper
import NIOSSL
import Path

struct OpenSSLServiceDefault: OpenSSLService, Sendable {
    private let logger: any LoggerWrapper
    private let fileManager: FileManagerProtocol
    private let verbose: Bool
    private let openSSLCommand: any OpenSSLCommand

    init(
        logger: any LoggerWrapper,
        fileManager: FileManagerProtocol,
        verbose: Bool,
        openSSLCommand: any OpenSSLCommand
    ) {
        self.logger = logger
        self.fileManager = fileManager
        self.verbose = verbose
        self.openSSLCommand = openSSLCommand
    }

    func signingCertificate(at file: AbsolutePath, password: String) async throws -> Data {
        try await openSSLCommand.signingCertificate(at: file, password: password)
    }

    // MARK: - Cert inspection

    func extractCommonName(fromCer file: AbsolutePath) async throws -> String {
        logger.debug(for: Self.self, message: "Extracting CN from .cer \(file.pathString)")

        let pemFile = try file.parentDirectory
            .appending(component: file.basename)
            .addExtension("pem")

        let arguments = [
            "x509",
            "-inform", "DER",
            "-in", file.pathString,
            "-out", pemFile.pathString,
            "-outform", "PEM"
        ]
        try await openSSLCommand.runOpenSSL(using: arguments)

        defer { try? fileManager.removeItem(at: pemFile.path) }
        return try readCommonName(fromPEM: pemFile, source: ".cer")
    }

    func extractCommonName(fromP12 file: AbsolutePath, password: String) async throws -> String {
        logger.debug(for: Self.self, message: "Extracting CN from .p12 \(file.pathString)")

        let pemFile = try file.parentDirectory
            .appending(component: file.basename)
            .addExtension("pem")

        // `-nokeys -clcerts` skips the private key in the PEM output (we only need the cert
        // for the CN lookup); `-nodes` writes the PEM unencrypted, which is fine for a temp
        // file we delete on defer.
        let arguments = [
            "pkcs12",
            "-in", file.pathString,
            "-nokeys",
            "-clcerts",
            "-nodes",
            "-password", "pass:\(password)",
            "-out", pemFile.pathString
        ]
        try await openSSLCommand.runOpenSSL(using: arguments)

        defer { try? fileManager.removeItem(at: pemFile.path) }
        return try readCommonName(fromPEM: pemFile, source: ".p12")
    }

    // MARK: - File encrypt / decrypt

    func encryptFile(at file: AbsolutePath, password: String) async throws {
        // Use the .enc sibling as the openssl output target, then atomically swap it back
        // over the original file path. Keeps the same on-disk contract as the historic
        // EncryptionServiceDefault implementation.
        let toEncrypt = try file.addExtension("backup")

        let arguments = [
            "enc", "-aes-256-cbc",
            "-pbkdf2",
            "-in", file.pathString,
            "-out", toEncrypt.pathString,
            "-a",
            "-pass", "pass:\(password)",
            "-md", "md5"
        ]
        try await openSSLCommand.runOpenSSL(using: arguments)

        try fileManager.removeItem(atPath: file.pathString)
        let data = fileManager.contents(atPath: toEncrypt.pathString)
        fileManager.createFile(atPath: file.pathString, contents: data, attributes: nil)
        try fileManager.removeItem(atPath: toEncrypt.pathString)
    }

    func decryptFile(at file: AbsolutePath, password: String) async throws {
        // Inverse of encryptFile — stage the ciphertext under .enc, then write plaintext
        // back to the original path.
        let data = fileManager.contents(atPath: file.pathString)
        let encrypted = try file.addExtension("backup")
        fileManager.createFile(atPath: encrypted.pathString, contents: data, attributes: nil)
        try fileManager.removeItem(atPath: file.pathString)

        let arguments = [
            "enc", "-aes-256-cbc",
            "-pbkdf2",
            "-d",
            "-in", encrypted.pathString,
            "-out", file.pathString,
            "-a",
            "-pass", "pass:\(password)",
            "-md", "md5"
        ]
        do {
            try await openSSLCommand.runOpenSSL(using: arguments)
        } catch {
            // A wrong password leaves an empty output behind: put the ciphertext back before failing.
            try? fileManager.removeItem(atPath: file.pathString)
            try fileManager.moveItem(atPath: encrypted.pathString, toPath: file.pathString)
            throw error
        }
        try fileManager.removeItem(atPath: encrypted.pathString)
    }

    // MARK: - Encryption status

    func isEncrypted(at file: AbsolutePath) -> Bool {
        logger.debug(for: Self.self, message: "Checking encryption status of \(file.pathString)")

        // openssl enc -pbkdf2 -a always begins with the base64 encoding of the
        // "Salted__" magic + 8 random salt bytes. The first 10 base64 chars are
        // deterministic ("U2FsdGVkX1"); the 11th depends on salt[0].
        let prefix = Data("U2FsdGVkX1".utf8)
        guard let data = fileManager.contents(atPath: file.pathString),
              data.count >= prefix.count
        else {
            return false
        }

        return data.prefix(prefix.count) == prefix
    }

    // MARK: Privates

    private func readCommonName(fromPEM pemFile: AbsolutePath, source: String) throws -> String {
        let pem = try NIOSSLCertificate(file: pemFile.pathString, format: .pem)
        guard let name = pem.subjectName.first(where: { $0.type == .commonName })?.value else {
            logger.trace(for: Self.self, message: "failure: can not read name from \(source) PEM")
            throw SecurityError.canNotReadNameFromPEM
        }

        logger.debug(for: Self.self, message: "Extracted CN \"\(name)\" from \(source)")
        return name
    }
}

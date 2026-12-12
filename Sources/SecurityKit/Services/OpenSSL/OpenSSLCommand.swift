import Foundation
import NIOSSL
import Path

public protocol OpenSSLCommand: Sendable {
    /// In-memory signing inspection. Input and output may contain secrets and must never be logged.
    func inspect(using arguments: [String], input: Data) async throws -> Data
    func runOpenSSL(using parameters: [String]) async throws
}

extension OpenSSLCommand {
    /// Keep the password on stdin and the unencrypted PEM in memory only.
    func signingCertificate(at file: AbsolutePath, password: String) async throws -> Data {
        do {
            try Task.checkCancellation()
            let der: Data
            var publicKey: Data?
            switch file.extension?.lowercased() {
            case "p12":
                let pem = try await inspect(
                    using: ["pkcs12", "-in", file.pathString, "-clcerts", "-nodes", "-passin", "stdin"],
                    input: Data((password + "\n").utf8)
                )
                publicKey = try await inspect(using: ["pkey", "-pubout", "-outform", "DER"], input: pem)
                der = try await inspect(using: ["x509", "-outform", "DER"], input: pem)
            case "cer":
                der = try Data(contentsOf: file.path)
            default:
                throw SecurityError.invalidSigningAsset(file.basename)
            }

            let cert = try NIOSSLCertificate(bytes: Array(der), format: .der)
            let now = Date().timeIntervalSince1970
            guard Double(cert.notValidBefore) <= now, now < Double(cert.notValidAfter) else {
                throw SecurityError.invalidSigningAsset(file.basename)
            }

            if let publicKey {
                let certificateKey = try cert.extractPublicKey().toSPKIBytes()
                guard publicKey == Data(certificateKey) else {
                    throw SecurityError.invalidSigningAsset(file.basename)
                }
            }
            return der
        } catch {
            // Command errors can carry captured output, including an unencrypted private key.
            try Task.checkCancellation()
            throw SecurityError.invalidSigningAsset(file.basename)
        }
    }
}

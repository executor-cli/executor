import Foundation
import Path

/// Wraps every `/usr/bin/openssl` invocation used by SecurityKit. Consumers get a
/// high-level, mockable surface for cert inspection (`.cer` / `.p12` Common-Name
/// extraction) and AES-256-CBC encrypt/decrypt.
///
/// Construction lives on ``SecurityKitFactory/makeOpenSSLService(logger:fileManager:verbose:)``.
public protocol OpenSSLService: Sendable {
    /// Checks the validity window and, for P12, verifies the private key against the leaf.
    func signingCertificate(at file: AbsolutePath, password: String) async throws -> Data

    /// Extracts the Common Name from a DER-encoded `.cer` certificate.
    /// - Parameter file: Absolute path to the `.cer` file to inspect.
    func extractCommonName(fromCer file: AbsolutePath) async throws -> String

    /// Extracts the Common Name from a PKCS#12 (`.p12`) archive.
    /// - Parameters:
    ///   - file: Absolute path to the `.p12` archive.
    ///   - password: Password the archive was exported with.
    func extractCommonName(fromP12 file: AbsolutePath, password: String) async throws -> String

    /// Encrypts a file in place using `openssl enc -aes-256-cbc -pbkdf2 -a -md md5`.
    /// - Parameters:
    ///   - file: File to encrypt; replaced with its ciphertext.
    ///   - password: Symmetric password used to derive the AES key.
    func encryptFile(at file: AbsolutePath, password: String) async throws

    /// Decrypts a file in place using `openssl enc -aes-256-cbc -pbkdf2 -d -a -md md5`.
    /// - Parameters:
    ///   - file: File to decrypt; replaced with its plaintext.
    ///   - password: Symmetric password used to derive the AES key.
    func decryptFile(at encrypted: AbsolutePath, password: String) async throws

    /// Reports whether `file` is already in the ciphertext format produced by ``encryptFile(at:password:)``.
    ///
    /// Header sniff for the base64-armored `Salted__` prefix that `openssl enc -pbkdf2 -a`
    /// emits. The check does not validate the password or attempt to decrypt — a plaintext
    /// file whose first 10 bytes happen to spell `"U2FsdGVkX1"` is a (very unlikely) false positive.
    /// - Parameter file: Absolute path to inspect.
    /// - Returns: `true` when the leading bytes match the OpenSSL salted-base64 header.
    func isEncrypted(at file: AbsolutePath) -> Bool
}

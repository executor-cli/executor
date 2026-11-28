import ExecutorCore
import Foundation

/// Records the outcome of `MatchServices.installCertificates(...)`.
public struct MatchInstalledCertificates: Sendable, Equatable {
    /// Resolved target keychain path. Useful for follow-up `listCertificates(in:)` calls.
    public let keychain: AbsolutePath
    /// Source `.cer` / `.p12` files that were imported during this invocation.
    public let imported: [AbsolutePath]
    /// Source files skipped because `canImportCert` reported the certificate is already in
    /// the keychain.
    public let skipped: [AbsolutePath]

    public init(keychain: AbsolutePath, imported: [AbsolutePath], skipped: [AbsolutePath]) {
        self.keychain = keychain
        self.imported = imported
        self.skipped = skipped
    }
}

import Foundation

/// Two-section view of `security find-identity -p basic <keychain>` output.
///
/// The system tool prints both the broader **Matching identities** block (every cert that
/// physically lives in the keychain) and the **Valid identities only** subset (trust-validated).
/// We surface them separately so the post-install summary and the `keychain list-certs` leaf
/// can show on-disk truth alongside the signing-ready subset without double-counting.
public struct IdentityListing: Sendable, Equatable {
    public let matching: [Identity]
    public let valid: [Identity]

    public init(matching: [Identity] = [], valid: [Identity] = []) {
        self.matching = matching
        self.valid = valid
    }

    public static let empty = IdentityListing()

    public var isEmpty: Bool {
        matching.isEmpty && valid.isEmpty
    }
}

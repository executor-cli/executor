import ExecutorCore
import Foundation

/// A structure representing authentication credentials used for interacting with App Store Connect via API.
///
/// This is typically used for authenticating uploads with tools like `altool` or other Xcode-related
/// operations.
public struct XcodeAuth: Sendable {
    /// The App Store Connect API key (JWT key ID).
    public let privateKeyID: String

    /// The App Store Connect API issuer ID.
    public let issuerID: String

    /// The folder where we will found de `.p8`
    public let appleAPITokenDirectory: AbsolutePath

    /// The private key
    public let privateKey: String

    /// The Key p8 file path
    public var authKeyP8File: AbsolutePath {
        appleAPITokenDirectory.appending(component: "AuthKey_\(privateKeyID).p8")
    }

    /// Creates a new instance of `XcodeAuth`.
    ///
    /// - Parameters:
    ///   - apiKey: The key ID used for authentication.
    ///   - issuerID: The issuer ID used for authentication.
    public init(
        issuerID: String,
        privateKeyID: String,
        privateKey: String,
        appleAPITokenDirectory: AbsolutePath
    ) {
        self.privateKeyID = privateKeyID
        self.issuerID = issuerID
        self.privateKey = privateKey
        self.appleAPITokenDirectory = appleAPITokenDirectory
    }
}

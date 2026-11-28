import Foundation

public struct OrchestratorMatchParameters: Sendable {
    public let keychain: String?
    public let keychainPassword: String?
    public let p12Password: String?

    public init(keychain: String?, keychainPassword: String?, p12Password: String?) {
        self.keychain = keychain
        self.keychainPassword = keychainPassword
        self.p12Password = p12Password
    }
}

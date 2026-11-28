import Foundation

/// Codes live as constants, not an enum, so feature modules can add their own
/// without taking a dependency on this one.
extension SecurityFailure.Code {
    static let emptyKeychainName: SecurityFailure.Code = .init(rawValue: "empty_keychain_name")
}

extension SecurityFailure {
    static func emptyKeychainName() -> Self {
        SecurityFailure(
            code: .emptyKeychainName,
            reason: "Found empty Keyhain",
            solution: [
                "Add a keychain name using arguments: `--keychain <password>"
            ]
        )
    }
}

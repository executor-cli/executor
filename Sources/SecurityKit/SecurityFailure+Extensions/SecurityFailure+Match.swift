import Foundation

/// Codes live as constants, not an enum, so feature modules can add their own
/// without taking a dependency on this one.
extension SecurityFailure.Code {
    static let noMatchPassword: SecurityFailure.Code = .init(
        rawValue: "no_keychain_password"
    )
    static let noP12Password: SecurityFailure.Code = .init(rawValue: "no_p12_password")
}

extension SecurityFailure {
    static func noMatchPassword() -> Self {
        SecurityFailure(
            code: .noMatchPassword,
            reason: "Not found keychain password",
            solution: [
                "Add a password using arguments: `--password <password>",
                "Create an environment variable: `KEYCHAIN_PASSWORD=<password>",
                "Create an environment variable: `KEY_PASSWORD=<password>"
            ]
        )
    }

    static func noP12Password() -> Self {
        SecurityFailure(
            code: .noP12Password,
            reason: "Not found p12 password",
            solution: [
                "Add a password using arguments: `--p12-password <password>",
                "Create an environment variable: `P12_PASSWORD=<password>"
            ]
        )
    }
}

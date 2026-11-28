import Foundation
import Path

struct AbsolutePathError: Error, Sendable, Hashable {
    struct Code: RawRepresentable, Hashable, Sendable {
        let rawValue: String

        init(rawValue: String) {
            self.rawValue = rawValue
        }
    }

    /// The machine-readable error code.
    let code: Code
    /// A human-readable explanation of why this error occurred.
    let reason: String
    /// An actionable suggestion for how to resolve this error.
    let solution: [String]

    /// Creates an authentication error.
    /// - Parameters:
    ///   - code: The error code identifying the failure category.
    ///   - reason: A description of why the error occurred.
    ///   - solutions: A suggestion for how to fix the error.
    init(code: Code, reason: String, solution: [String]) {
        self.code = code
        self.reason = reason
        self.solution = solution
    }
}

// MARK: - LocalizedError

extension AbsolutePathError: LocalizedError {
    var errorDescription: String? {
        reason
    }

    var recoverySuggestion: String? {
        solution.joined(separator: "\n")
    }
}

// MARK: - CustomStringConvertible

extension AbsolutePathError: CustomStringConvertible {
    var description: String {
        "AuthenticationError[\(code.rawValue)]: \(reason) Solution: \(solution)"
    }
}

// MARK: - Core Error Codes

extension AbsolutePathError.Code {
    // MARK: - Conversion

    /// A string could not be converted to a valid URL.
    static let notFoundExtension = AbsolutePathError
        .Code(rawValue: "not_found_extension")
    /// A byte array could not be decoded into a UTF-8 string.
    static let extensionNotEqual = AbsolutePathError
        .Code(rawValue: "extension_not_equal")
}

// MARK: - Core Static Factories

extension AbsolutePathError {
    // MARK: Conversion

    /// The string value is not a valid URL.
    /// - Parameter value: The string that failed URL conversion.
    /// - Returns: An `AuthenticationError` describing the failure.
    static func notFoundExtension() -> Self {
        AbsolutePathError(
            code: .notFoundExtension,
            reason: "No file extension was found in the string.",
            solution: ["Verify that the string is a valid URL."]
        )
    }

    /// The byte array does not contain valid UTF-8 data.
    /// - Returns: An `AuthenticationError` describing the failure.
    static func extensionNotEqual(file: String, cible: String) -> Self {
        AbsolutePathError(
            code: .extensionNotEqual,
            reason: "The file extension '\(file)' does not match the expected '\(cible)'",
            solution: ["Specify the correct file extension"]
        )
    }
}

extension AbsolutePath {
    func addExtension(_ ext: String) throws -> AbsolutePath {
        try AbsolutePath(validating: "\(pathString).\(ext)")
    }

    func removeExtension(_ ext: String) throws -> AbsolutePath {
        guard let `extension` = self.extension else {
            throw AbsolutePathError.notFoundExtension()
        }
        guard `extension` == ext else {
            throw AbsolutePathError.extensionNotEqual(file: `extension`, cible: ext)
        }

        return parentDirectory.appending(component: basenameWithoutExt)
    }
}

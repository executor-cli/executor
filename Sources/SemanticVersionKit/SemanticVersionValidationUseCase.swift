import Foundation

/// A use case to validate semantic version.
public protocol SemanticVersionValidationUseCase: Sendable {
    /// Verifies if the current version is a valid version.
    ///
    /// - Parameters:
    ///   - currentVersion: The current version string (e.g., "17.0", "18.1.2").
    ///   - expectedVersion: The expected version string to compare against.
    /// - Returns: `true` if there is a major version mismatch, indicating a potential compatibility issue.
    func isMajorVersionValid(currentVersion: String, expectedVersion: String) throws -> Bool
}

struct SemanticVersionValidationUseCaseDefault: SemanticVersionValidationUseCase {
    func isMajorVersionValid(currentVersion: String, expectedVersion: String) throws -> Bool {
        guard let currentMajor = SemanticVersion(currentVersion) else {
            throw SemanticVersionError.notValidVersion(currentVersion)
        }
        guard let expectedMajor = SemanticVersion(expectedVersion) else {
            throw SemanticVersionError.notValidVersion(expectedVersion)
        }

        return currentMajor.major == expectedMajor.major
    }
}

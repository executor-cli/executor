import ExecutorCore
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
    private let log: ServiceLog

    init(log: ServiceLog = ServiceLog()) {
        self.log = log
    }

    func isMajorVersionValid(currentVersion: String, expectedVersion: String) throws -> Bool {
        log.debug("[semantic-version] Checking major versions")
        guard let currentMajor = SemanticVersion(currentVersion) else {
            log.error("[semantic-version] Invalid current version")
            throw SemanticVersionError.notValidVersion(currentVersion)
        }
        guard let expectedMajor = SemanticVersion(expectedVersion) else {
            log.error("[semantic-version] Invalid expected version")
            throw SemanticVersionError.notValidVersion(expectedVersion)
        }

        let matches = currentMajor.major == expectedMajor.major
        log
            .debug(matches ? "[semantic-version] Major versions match" :
                "[semantic-version] Major versions differ")
        return matches
    }
}

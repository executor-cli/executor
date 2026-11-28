import SemanticVersionKit
@testable import DestinationDevices

final class SemanticVersionValidationUseCaseMock: SemanticVersionValidationUseCase, @unchecked Sendable {
    // MARK: - isMajorVersionValid

    var isMajorVersionValidThrowableError: Error?
    var isMajorVersionValidCallsCount = 0
    var isMajorVersionValidCalled: Bool {
        isMajorVersionValidCallsCount > 0
    }

    var isMajorVersionValidReceivedArguments: (currentVersion: String, expectedVersion: String)?
    var isMajorVersionValidReceivedInvocations: [(currentVersion: String, expectedVersion: String)] = []
    var isMajorVersionValidReturnValue: Bool!
    var isMajorVersionValidClosure: ((String, String) throws -> Bool)?

    func isMajorVersionValid(currentVersion: String, expectedVersion: String) throws -> Bool {
        if let error = isMajorVersionValidThrowableError {
            throw error
        }
        isMajorVersionValidCallsCount += 1
        isMajorVersionValidReceivedArguments = (currentVersion, expectedVersion)
        isMajorVersionValidReceivedInvocations.append((currentVersion, expectedVersion))
        return try isMajorVersionValidClosure
            .map { try $0(currentVersion, expectedVersion) } ?? isMajorVersionValidReturnValue
    }
}

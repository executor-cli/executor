import XCTest
@testable import SecurityKit

final class SecurityIdentitiesUseCaseMock: SecurityIdentitiesUseCase, @unchecked Sendable {
    // MARK: - parseIdentities

    var parseIdentitiesFromThrowableError: Error?
    var parseIdentitiesFromCallsCount = 0
    var parseIdentitiesFromCalled: Bool {
        parseIdentitiesFromCallsCount > 0
    }

    var parseIdentitiesFromReceivedOutput: String?
    var parseIdentitiesFromReceivedInvocations: [String] = []
    var parseIdentitiesFromReturnValue: IdentityListing = .empty
    var parseIdentitiesFromClosure: ((String) throws -> IdentityListing)?

    func parseIdentities(from output: String) throws -> IdentityListing {
        if let error = parseIdentitiesFromThrowableError {
            throw error
        }
        parseIdentitiesFromCallsCount += 1
        parseIdentitiesFromReceivedOutput = output
        parseIdentitiesFromReceivedInvocations.append(output)
        return try parseIdentitiesFromClosure.map { try $0(output) }
            ?? parseIdentitiesFromReturnValue
    }
}

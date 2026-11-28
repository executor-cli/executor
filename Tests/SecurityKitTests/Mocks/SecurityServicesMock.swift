import XCTest
@testable import SecurityKit

final class SecurityServicesMock: SecurityServices, @unchecked Sendable {
    // MARK: - findIdentity

    var findIdentityVerboseThrowableError: Error?
    var findIdentityVerboseCallsCount = 0
    var findIdentityVerboseCalled: Bool {
        findIdentityVerboseCallsCount > 0
    }

    var findIdentityVerboseReceivedVerbose: Bool?
    var findIdentityVerboseReceivedInvocations: [Bool] = []
    var findIdentityVerboseReturnValue: String!
    var findIdentityVerboseClosure: ((Bool) throws -> String)?

    func findIdentity(verbose: Bool) throws -> String {
        if let error = findIdentityVerboseThrowableError {
            throw error
        }
        findIdentityVerboseCallsCount += 1
        findIdentityVerboseReceivedVerbose = verbose
        findIdentityVerboseReceivedInvocations.append(verbose)
        return try findIdentityVerboseClosure.map { try $0(verbose) }
            ?? findIdentityVerboseReturnValue
    }
}

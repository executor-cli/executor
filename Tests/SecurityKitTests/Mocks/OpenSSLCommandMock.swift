import Foundation
@testable import SecurityKit

final class OpenSSLCommandMock: OpenSSLCommand, @unchecked Sendable {
    func inspect(using arguments: [String], input: Data) throws -> Data {
        throw SecurityError.invalidSigningAsset("unexpected inspection")
    }

    // MARK: - runOpenSSL

    var runOpenSSLUsingThrowableError: Error?
    var runOpenSSLUsingCallsCount = 0
    var runOpenSSLUsingCalled: Bool {
        runOpenSSLUsingCallsCount > 0
    }

    var runOpenSSLUsingReceivedParameters: [String]?
    var runOpenSSLUsingReceivedInvocations: [[String]] = []
    var runOpenSSLUsingClosure: (([String]) throws -> Void)?

    func runOpenSSL(using parameters: [String]) throws {
        runOpenSSLUsingCallsCount += 1
        runOpenSSLUsingReceivedParameters = parameters
        runOpenSSLUsingReceivedInvocations.append(parameters)
        if let error = runOpenSSLUsingThrowableError {
            throw error
        }
        try runOpenSSLUsingClosure?(parameters)
    }
}

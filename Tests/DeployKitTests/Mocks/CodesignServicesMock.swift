import Foundation
@testable import DeployKit
@testable import SecurityKit

final class CodesignServicesMock: CodesignServices, @unchecked Sendable {
    // MARK: - codesign

    var codesignParametersVerboseThrowableError: Error?
    var codesignParametersVerboseCallsCount = 0
    var codesignParametersVerboseCalled: Bool {
        codesignParametersVerboseCallsCount > 0
    }

    var codesignParametersVerboseReceivedInvocations: [(
        parameters: [String],
        verbose: Bool
    )] = []
    var codesignParametersVerboseClosure: (([String], Bool) throws -> Void)?

    func codesign(
        parameters: [String],
        verbose: Bool
    ) throws {
        if let error = codesignParametersVerboseThrowableError {
            throw error
        }
        codesignParametersVerboseCallsCount += 1
        codesignParametersVerboseReceivedInvocations.append((
            parameters: parameters,
            verbose: verbose
        ))
        try codesignParametersVerboseClosure?(parameters, verbose)
    }
}

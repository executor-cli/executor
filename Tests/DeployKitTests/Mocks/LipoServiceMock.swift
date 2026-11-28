import Foundation
@testable import DeployKit
@testable import SwiftPackage

final class LipoServiceMock: LipoService, @unchecked Sendable {
    // MARK: - lipo

    var lipoParametersVerboseThrowableError: Error?
    var lipoParametersVerboseCallsCount = 0
    var lipoParametersVerboseCalled: Bool {
        lipoParametersVerboseCallsCount > 0
    }

    var lipoParametersVerboseReceivedInvocations: [(
        parameters: [String],
        verbose: Bool
    )] = []
    var lipoParametersVerboseReturnValue: String!
    var lipoParametersVerboseClosure: (([String], Bool) throws -> String)?

    func lipo(
        parameters: [String],
        verbose: Bool
    ) throws -> String {
        if let error = lipoParametersVerboseThrowableError {
            throw error
        }
        lipoParametersVerboseCallsCount += 1
        lipoParametersVerboseReceivedInvocations.append((
            parameters: parameters,
            verbose: verbose
        ))
        return try lipoParametersVerboseClosure.map { try $0(parameters, verbose) }
            ?? lipoParametersVerboseReturnValue
    }
}

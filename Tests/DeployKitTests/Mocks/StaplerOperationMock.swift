import ExecutorCore
import Foundation
@testable import DeployKit

final class StaplerOperationMock: StaplerOperation, @unchecked Sendable {
    // MARK: - staple

    var stapleExportFileVerboseThrowableError: Error?
    var stapleExportFileVerboseCallsCount = 0
    var stapleExportFileVerboseCalled: Bool {
        stapleExportFileVerboseCallsCount > 0
    }

    var stapleExportFileVerboseReceivedInvocations: [(
        filePath: AbsolutePath,
        verbose: Bool
    )] = []
    var stapleExportFileVerboseClosure: ((AbsolutePath, Bool) throws -> Void)?

    func staple(
        exportFile filePath: AbsolutePath,
        verbose: Bool
    ) throws {
        if let error = stapleExportFileVerboseThrowableError {
            throw error
        }
        stapleExportFileVerboseCallsCount += 1
        stapleExportFileVerboseReceivedInvocations.append((
            filePath: filePath,
            verbose: verbose
        ))
        try stapleExportFileVerboseClosure?(filePath, verbose)
    }
}

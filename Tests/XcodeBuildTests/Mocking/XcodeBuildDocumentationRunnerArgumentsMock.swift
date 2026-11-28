import DestinationDevices
@testable import XcodeBuild

final class XcodeBuildDocumentationRunnerArgumentsMock: XcodeBuildDocumentationRunnerArguments,
    @unchecked Sendable {
    // MARK: - build

    var buildCallsCount = 0
    var buildThrowableError: Error?
    var buildReturnValue: (args: [String], env: [String: String]) = ([], [:])

    func build(
        parameters: XcodeBuildParameters,
        platform: Platform
    ) throws -> (args: [String], env: [String: String]) {
        buildCallsCount += 1
        if let error = buildThrowableError {
            throw error
        }
        return buildReturnValue
    }

    // MARK: - documentation

    var documentationCallsCount = 0
    var documentationThrowableError: Error?
    var documentationReturnValue: [String] = []

    func documentation(
        parameters: XcodeBuildParameters,
        platform: Platform
    ) throws -> [String] {
        documentationCallsCount += 1
        if let error = documentationThrowableError {
            throw error
        }
        return documentationReturnValue
    }
}

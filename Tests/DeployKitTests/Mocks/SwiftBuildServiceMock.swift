import ExecutorCore
import Foundation
@testable import DeployKit
@testable import SwiftPackage

final class SwiftBuildServiceMock: SwiftBuildService, @unchecked Sendable {
    // MARK: - build

    var buildArchParametersCreationLogsPathFileManagerVerboseThrowableError: Error?
    var buildArchParametersCreationLogsPathFileManagerVerboseCallsCount = 0
    var buildArchParametersCreationLogsPathFileManagerVerboseCalled: Bool {
        buildArchParametersCreationLogsPathFileManagerVerboseCallsCount > 0
    }

    var buildArchParametersCreationLogsPathFileManagerVerboseReceivedInvocations: [(
        arch: SwiftBuildArch,
        parameters: [String],
        creationLogsPath: AbsolutePath?,
        verbose: Bool
    )] = []
    var buildArchParametersCreationLogsPathFileManagerVerboseClosure: ((
        SwiftBuildArch, [String], AbsolutePath?, FileManagerProtocol, Bool
    ) throws -> Void)?

    func build(
        arch: SwiftBuildArch,
        parameters: [String],
        creationLogsPath: AbsolutePath?,
        fileManager: FileManagerProtocol,
        verbose: Bool
    ) throws {
        if let error = buildArchParametersCreationLogsPathFileManagerVerboseThrowableError {
            throw error
        }
        buildArchParametersCreationLogsPathFileManagerVerboseCallsCount += 1
        buildArchParametersCreationLogsPathFileManagerVerboseReceivedInvocations.append((
            arch: arch,
            parameters: parameters,
            creationLogsPath: creationLogsPath,
            verbose: verbose
        ))
        try buildArchParametersCreationLogsPathFileManagerVerboseClosure?(
            arch, parameters, creationLogsPath, fileManager, verbose
        )
    }

    // MARK: - showBuildPath

    var showBuildPathArchParametersVerboseThrowableError: Error?
    var showBuildPathArchParametersVerboseCallsCount = 0
    var showBuildPathArchParametersVerboseCalled: Bool {
        showBuildPathArchParametersVerboseCallsCount > 0
    }

    var showBuildPathArchParametersVerboseReceivedInvocations: [(
        arch: SwiftBuildArch,
        parameters: [String],
        verbose: Bool
    )] = []
    var showBuildPathArchParametersVerboseReturnValue: String!
    var showBuildPathArchParametersVerboseClosure: ((SwiftBuildArch, [String], Bool) throws -> String)?

    func showBuildPath(
        arch: SwiftBuildArch,
        parameters: [String],
        verbose: Bool
    ) throws -> String {
        if let error = showBuildPathArchParametersVerboseThrowableError {
            throw error
        }
        showBuildPathArchParametersVerboseCallsCount += 1
        showBuildPathArchParametersVerboseReceivedInvocations.append((
            arch: arch,
            parameters: parameters,
            verbose: verbose
        ))
        return try showBuildPathArchParametersVerboseClosure.map { try $0(arch, parameters, verbose) }
            ?? showBuildPathArchParametersVerboseReturnValue
    }
}

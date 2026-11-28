import ExecutorCore
import Foundation
@testable import DeployKit

final class PkgServicesMock: PkgServices, @unchecked Sendable {
    // MARK: - pkgbuild

    var pkgbuildParametersVerboseThrowableError: Error?
    var pkgbuildParametersVerboseCallsCount = 0
    var pkgbuildParametersVerboseCalled: Bool {
        pkgbuildParametersVerboseCallsCount > 0
    }

    var pkgbuildParametersVerboseReceivedInvocations: [(
        parameters: [String],
        verbose: Bool
    )] = []
    var pkgbuildParametersVerboseClosure: (([String], Bool) throws -> Void)?

    func pkgbuild(
        parameters: [String],
        verbose: Bool
    ) throws {
        if let error = pkgbuildParametersVerboseThrowableError {
            throw error
        }
        pkgbuildParametersVerboseCallsCount += 1
        pkgbuildParametersVerboseReceivedInvocations.append((
            parameters: parameters,
            verbose: verbose
        ))
        try pkgbuildParametersVerboseClosure?(parameters, verbose)
    }

    // MARK: - productBuild

    var productBuildParametersVerboseThrowableError: Error?
    var productBuildParametersVerboseCallsCount = 0
    var productBuildParametersVerboseCalled: Bool {
        productBuildParametersVerboseCallsCount > 0
    }

    var productBuildParametersVerboseReceivedInvocations: [(
        parameters: [String],
        verbose: Bool
    )] = []
    var productBuildParametersVerboseClosure: (([String], Bool) throws -> Void)?

    func productBuild(
        parameters: [String],
        verbose: Bool
    ) throws {
        if let error = productBuildParametersVerboseThrowableError {
            throw error
        }
        productBuildParametersVerboseCallsCount += 1
        productBuildParametersVerboseReceivedInvocations.append((
            parameters: parameters,
            verbose: verbose
        ))
        try productBuildParametersVerboseClosure?(parameters, verbose)
    }

    // MARK: - spctl

    var spctlExportFileVerboseThrowableError: Error?
    var spctlExportFileVerboseCallsCount = 0
    var spctlExportFileVerboseCalled: Bool {
        spctlExportFileVerboseCallsCount > 0
    }

    var spctlExportFileVerboseReceivedInvocations: [(
        filePath: AbsolutePath,
        verbose: Bool
    )] = []
    var spctlExportFileVerboseClosure: ((AbsolutePath, Bool) throws -> Void)?

    func spctl(
        exportFile filePath: AbsolutePath,
        verbose: Bool
    ) throws {
        if let error = spctlExportFileVerboseThrowableError {
            throw error
        }
        spctlExportFileVerboseCallsCount += 1
        spctlExportFileVerboseReceivedInvocations.append((
            filePath: filePath,
            verbose: verbose
        ))
        try spctlExportFileVerboseClosure?(filePath, verbose)
    }
}

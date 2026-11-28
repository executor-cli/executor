import ExecutorCore
import Foundation
@testable import SwiftPackage

final class SwiftReleaseUseCaseMock: SwiftReleaseUseCase, @unchecked Sendable {
    // MARK: - release

    var releaseArchSchemeVerboseThrowableError: Error?
    var releaseArchSchemeVerboseCallsCount = 0
    var releaseArchSchemeVerboseCalled: Bool {
        releaseArchSchemeVerboseCallsCount > 0
    }

    var releaseArchSchemeVerboseReceivedInvocations: [(
        arch: String,
        scheme: String,
        verbose: Bool
    )] = []
    var releaseArchSchemeVerboseClosure: ((String, String, Bool) throws -> Void)?

    func release(
        arch: String,
        scheme: String,
        verbose: Bool
    ) throws {
        if let error = releaseArchSchemeVerboseThrowableError {
            throw error
        }
        releaseArchSchemeVerboseCallsCount += 1
        releaseArchSchemeVerboseReceivedInvocations.append((
            arch: arch,
            scheme: scheme,
            verbose: verbose
        ))
        try releaseArchSchemeVerboseClosure?(arch, scheme, verbose)
    }

    // MARK: - getReleasePath

    var getReleasePathArchVerboseThrowableError: Error?
    var getReleasePathArchVerboseCallsCount = 0
    var getReleasePathArchVerboseCalled: Bool {
        getReleasePathArchVerboseCallsCount > 0
    }

    var getReleasePathArchVerboseReceivedInvocations: [(
        arch: String,
        verbose: Bool
    )] = []
    var getReleasePathArchVerboseReturnValue: AbsolutePath =
        try! AbsolutePath(validating: "/tmp/build/release")
    var getReleasePathArchVerboseClosure: ((String, Bool) throws -> AbsolutePath)?

    func getReleasePath(
        arch: String,
        verbose: Bool
    ) throws -> AbsolutePath {
        if let error = getReleasePathArchVerboseThrowableError {
            throw error
        }
        getReleasePathArchVerboseCallsCount += 1
        getReleasePathArchVerboseReceivedInvocations.append((
            arch: arch,
            verbose: verbose
        ))
        return try getReleasePathArchVerboseClosure?(arch, verbose) ?? getReleasePathArchVerboseReturnValue
    }
}

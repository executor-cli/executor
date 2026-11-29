import ExecutorCore
import Foundation
import XCTest
@testable import CodeCoverage

enum CommandRunnerServiceTestError: Error {
    case notFoundJsonInBundle
    case canNotCreateAbsolutePath
    case canNotReadFile
    case canNotDecodeJson
}

final class CommandRunnerServiceMock: CommandRunnerService {
    // MARK: - xccov

    var xccovThrowableError: Error?
    var xccovCallsCount = 0
    var xccovCalled: Bool {
        xccovCallsCount > 0
    }

    var xccovReceivedXcresultFile: AbsolutePath?
    var xccovReceivedInvocations: [AbsolutePath] = []
    var xccovReturnValue: XcodeBuildCoverage!
    var xccovClosure: ((AbsolutePath) throws -> XcodeBuildCoverage)?

    func xccov(_ xcresultFile: AbsolutePath) throws -> XcodeBuildCoverage {
        if let error = xccovThrowableError {
            throw error
        }
        xccovCallsCount += 1
        xccovReceivedXcresultFile = xcresultFile
        xccovReceivedInvocations.append(xcresultFile)
        return try xccovClosure.map { try $0(xcresultFile) } ?? xccovReturnValue
    }

    // MARK: - export

    var exportExecutorPackageTestsInstrProfileIgnoreFilenameRegexThrowableError: Error?
    var exportExecutorPackageTestsInstrProfileIgnoreFilenameRegexCallsCount = 0
    var exportExecutorPackageTestsInstrProfileIgnoreFilenameRegexCalled: Bool {
        exportExecutorPackageTestsInstrProfileIgnoreFilenameRegexCallsCount > 0
    }

    var exportExecutorPackageTestsInstrProfileIgnoreFilenameRegexReceivedArguments: (
        executorPackageTests: AbsolutePath,
        instrProfile: AbsolutePath,
        ignoreFilenameRegex: String
    )?
    var exportExecutorPackageTestsInstrProfileIgnoreFilenameRegexReceivedInvocations: [(
        executorPackageTests: AbsolutePath,
        instrProfile: AbsolutePath,
        ignoreFilenameRegex: String
    )] = []
    var exportExecutorPackageTestsInstrProfileIgnoreFilenameRegexReturnValue: SwiftCoverageReport!
    var exportExecutorPackageTestsInstrProfileIgnoreFilenameRegexClosure: ((
        AbsolutePath,
        AbsolutePath,
        String
    ) throws -> SwiftCoverageReport)?

    var exportReceivedObjects: [AbsolutePath]?

    func export(
        executorPackageTests: AbsolutePath,
        objects: [AbsolutePath],
        instrProfile: AbsolutePath,
        ignoreFilenameRegex: String
    ) throws -> SwiftCoverageReport {
        exportReceivedObjects = objects
        if let error = exportExecutorPackageTestsInstrProfileIgnoreFilenameRegexThrowableError {
            throw error
        }
        exportExecutorPackageTestsInstrProfileIgnoreFilenameRegexCallsCount += 1
        exportExecutorPackageTestsInstrProfileIgnoreFilenameRegexReceivedArguments = (
            executorPackageTests: executorPackageTests,
            instrProfile: instrProfile,
            ignoreFilenameRegex: ignoreFilenameRegex
        )
        exportExecutorPackageTestsInstrProfileIgnoreFilenameRegexReceivedInvocations.append((
            executorPackageTests: executorPackageTests,
            instrProfile: instrProfile,
            ignoreFilenameRegex: ignoreFilenameRegex
        ))
        return try exportExecutorPackageTestsInstrProfileIgnoreFilenameRegexClosure.map { try $0(
            executorPackageTests,
            instrProfile,
            ignoreFilenameRegex
        ) } ?? exportExecutorPackageTestsInstrProfileIgnoreFilenameRegexReturnValue
    }
}

final class CommandRunnerServiceLinux: CommandRunnerService {
    let jsonDecoder: JSONDecoder

    init(jsonDecoder: JSONDecoder = JSONDecoder()) {
        self.jsonDecoder = jsonDecoder
    }

    func xccov(_ xcresultFile: Path.AbsolutePath) throws -> XcodeBuildCoverage {
        guard let path = Bundle.module.url(
            forResource: "XcodeBuildCoverage",
            withExtension: "json"
        ) else {
            XCTFail("Missing file: XcodeBuildCoverage.json")
            throw CommandRunnerServiceTestError.notFoundJsonInBundle
        }
        guard let filePath = AbsolutePath(argument: path.relativePath) else {
            XCTFail("Can't create XcodeBuildCoverage AbsolutePath")
            throw CommandRunnerServiceTestError.canNotCreateAbsolutePath
        }
        guard let data = FileManager.default.contents(atPath: filePath.pathString) else {
            throw CommandRunnerServiceTestError.canNotReadFile
        }

        return try jsonDecoder.decode(XcodeBuildCoverage.self, from: data)
    }

    func export(
        executorPackageTests: Path.AbsolutePath,
        objects: [Path.AbsolutePath],
        instrProfile: Path.AbsolutePath,
        ignoreFilenameRegex: String
    ) throws -> SwiftCoverageReport {
        guard let path = Bundle.module.url(
            forResource: "SwiftCoverageReport",
            withExtension: "json"
        ) else {
            XCTFail("Missing file: SwiftCoverageReport.json")
            throw CommandRunnerServiceTestError.notFoundJsonInBundle
        }
        guard let filePath = AbsolutePath(argument: path.relativePath) else {
            XCTFail("Can't create SwiftCoverageReport AbsolutePath")
            throw CommandRunnerServiceTestError.canNotCreateAbsolutePath
        }
        guard let data = FileManager.default.contents(atPath: filePath.pathString) else {
            throw CommandRunnerServiceTestError.canNotReadFile
        }

        return try jsonDecoder.decode(SwiftCoverageReport.self, from: data)
    }
}

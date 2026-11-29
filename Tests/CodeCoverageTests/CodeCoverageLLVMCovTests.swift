#if os(macOS)
import ExecutorCore
import Foundation
import XCTest
@testable import CodeCoverage

final class CodeCoverageLLVMCovTests: XCTestCase {
    private let executorPackageTests = AbsolutePath(argument: "/tmp/executorPackageTests")!
    private let instrProfile = AbsolutePath(argument: "/tmp/default.profdata")!

    // MARK: - Tests

    func test_run_passes_every_test_bundle_as_object() async throws {
        let mock = CommandRunnerServiceMock()
        mock
            .exportExecutorPackageTestsInstrProfileIgnoreFilenameRegexReturnValue =
            makeReport(linesPercent: 50)
        let otherBundle = try XCTUnwrap(AbsolutePath(argument: "/tmp/CalculatorTests"))

        _ = try await CodeCoverageLLVMCov(
            executorPackageTests: executorPackageTests,
            objects: [otherBundle],
            instrProfile: instrProfile,
            commandRunnerService: mock
        ).run()

        XCTAssertEqual(mock.exportReceivedObjects, [otherBundle])
    }

    func test_run_returns_lines_percent_rounded_to_two_decimals() async throws {
        // GIVEN
        let mock = CommandRunnerServiceMock()
        mock
            .exportExecutorPackageTestsInstrProfileIgnoreFilenameRegexReturnValue =
            makeReport(linesPercent: 76.555)

        let underTest = CodeCoverageLLVMCov(
            executorPackageTests: executorPackageTests,
            instrProfile: instrProfile,
            ignoreFilenameRegex: CodeCoverage.Constants.ignoreFilenameRegex,
            commandRunnerService: mock
        )

        // WHEN
        let result = try await underTest.run()

        // THEN
        XCTAssertEqual(result, 76.56)
    }

    func test_run_returns_zero_when_data_is_empty() async throws {
        // GIVEN
        let mock = CommandRunnerServiceMock()
        mock.exportExecutorPackageTestsInstrProfileIgnoreFilenameRegexReturnValue = SwiftCoverageReport(
            data: [],
            type: "llvm.coverage.json.export",
            version: "2.0.1"
        )

        let underTest = CodeCoverageLLVMCov(
            executorPackageTests: executorPackageTests,
            instrProfile: instrProfile,
            ignoreFilenameRegex: CodeCoverage.Constants.ignoreFilenameRegex,
            commandRunnerService: mock
        )

        // WHEN
        let result = try await underTest.run()

        // THEN
        XCTAssertEqual(result, 0.0)
    }

    func test_run_propagates_export_error() async {
        // GIVEN
        struct StubError: Error {}
        let mock = CommandRunnerServiceMock()
        mock.exportExecutorPackageTestsInstrProfileIgnoreFilenameRegexThrowableError = StubError()

        let underTest = CodeCoverageLLVMCov(
            executorPackageTests: executorPackageTests,
            instrProfile: instrProfile,
            ignoreFilenameRegex: CodeCoverage.Constants.ignoreFilenameRegex,
            commandRunnerService: mock
        )

        // WHEN / THEN
        await assertThrowsAsync { try await underTest.run() } errorHandler: { error in
            XCTAssertTrue(error is StubError)
        }
    }

    func test_run_forwards_init_paths_and_regex_to_command_runner() async throws {
        // GIVEN
        let regex = "custom-regex-here"
        let mock = CommandRunnerServiceMock()
        mock
            .exportExecutorPackageTestsInstrProfileIgnoreFilenameRegexReturnValue =
            makeReport(linesPercent: 50.0)

        let underTest = CodeCoverageLLVMCov(
            executorPackageTests: executorPackageTests,
            instrProfile: instrProfile,
            ignoreFilenameRegex: regex,
            commandRunnerService: mock
        )

        // WHEN
        _ = try await underTest.run()

        // THEN
        XCTAssertEqual(mock.exportExecutorPackageTestsInstrProfileIgnoreFilenameRegexCallsCount, 1)
        let received = mock.exportExecutorPackageTestsInstrProfileIgnoreFilenameRegexReceivedArguments
        XCTAssertEqual(received?.executorPackageTests, executorPackageTests)
        XCTAssertEqual(received?.instrProfile, instrProfile)
        XCTAssertEqual(received?.ignoreFilenameRegex, regex)
    }

    // MARK: - Helpers

    private func makeReport(linesPercent: Double) -> SwiftCoverageReport {
        let zeros = SwiftCoverageReport.Datum.Branches(count: 0, covered: 0, notcovered: nil, percent: 0)
        let lines = SwiftCoverageReport.Datum.Branches(
            count: 100,
            covered: 0,
            notcovered: nil,
            percent: linesPercent
        )
        let totals = SwiftCoverageReport.Datum.Totals(
            branches: zeros,
            functions: zeros,
            instantiations: zeros,
            lines: lines,
            regions: zeros
        )
        let datum = SwiftCoverageReport.Datum(files: [], functions: [], totals: totals)
        return SwiftCoverageReport(data: [datum], type: "llvm.coverage.json.export", version: "2.0.1")
    }
}
#endif

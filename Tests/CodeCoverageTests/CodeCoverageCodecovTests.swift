#if os(macOS)
import ExecutorCore
import Foundation
import XCTest
@testable import CodeCoverage

final class CodeCoverageCodecovTests: XCTestCase {
    private var tempDir: URL!

    override func setUpWithError() throws {
        try super.setUpWithError()
        tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("CodeCoverageCodecovTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        if let tempDir, FileManager.default.fileExists(atPath: tempDir.path) {
            try FileManager.default.removeItem(at: tempDir)
        }
        tempDir = nil
        try super.tearDownWithError()
    }

    func test_extract_code_coverage_from_codecov_json() throws {
        // GIVEN
        let projectPath = "/Users/amine/Developer/workspace/pass-application"

        guard let currentDirectory = AbsolutePath(argument: projectPath) else {
            XCTFail("Can't create currentDirectory AbsolutePath")
            return
        }
        guard let path = Bundle.module.url(
            forResource: "executor",
            withExtension: "json"
        ) else {
            XCTFail("Missing file: executor.json")
            return
        }
        guard let executor = AbsolutePath(argument: path.relativePath) else {
            XCTFail("Can't create executor AbsolutePath")
            return
        }

        // WHEN

        let underTest = CodeCoverageCodecov(
            currentDirectory: currentDirectory,
            codecovJsonPath: executor,
            ignoreFilenameRegex: CodeCoverage.Constants.ignoreFilenameRegex,
            coverageCalculator: CoverageCalculatorDefault()
        )

        let result = try underTest.run()

        // THEN
        XCTAssertEqual(result, Double(35.75))
    }

    func test_run_returns_zero_when_coverage_data_is_empty() throws {
        // GIVEN
        let jsonURL = tempDir.appendingPathComponent("empty.json")
        try #"{"data":[]}"#.write(to: jsonURL, atomically: true, encoding: .utf8)
        let currentDirectory = try XCTUnwrap(AbsolutePath(argument: tempDir.path))
        let codecovJsonPath = try XCTUnwrap(AbsolutePath(argument: jsonURL.path))

        let underTest = CodeCoverageCodecov(
            currentDirectory: currentDirectory,
            codecovJsonPath: codecovJsonPath,
            ignoreFilenameRegex: CodeCoverage.Constants.ignoreFilenameRegex,
            coverageCalculator: CoverageCalculatorDefault()
        )

        // WHEN
        let result = try underTest.run()

        // THEN
        XCTAssertEqual(result, 0.0)
    }

    func test_run_uses_injected_calculator() throws {
        // GIVEN: a non-empty payload whose file survives the default ignore regex.
        let jsonURL = tempDir.appendingPathComponent("payload.json")
        let payload = """
        {
            "data": [
                {
                    "files": [
                        {
                            "filename": "Sources/Foo.swift",
                            "summary": {
                                "lines": {
                                    "count": 10,
                                    "covered": 5,
                                    "percent": 50.0
                                }
                            }
                        }
                    ]
                }
            ]
        }
        """
        try payload.write(to: jsonURL, atomically: true, encoding: .utf8)
        let currentDirectory = try XCTUnwrap(AbsolutePath(argument: tempDir.path))
        let codecovJsonPath = try XCTUnwrap(AbsolutePath(argument: jsonURL.path))

        let calculator = ConstantCoverageCalculator(returnValue: 42.0)
        let underTest = CodeCoverageCodecov(
            currentDirectory: currentDirectory,
            codecovJsonPath: codecovJsonPath,
            ignoreFilenameRegex: CodeCoverage.Constants.ignoreFilenameRegex,
            coverageCalculator: calculator
        )

        // WHEN
        let result = try underTest.run()

        // THEN
        XCTAssertEqual(result, 42.0)
        XCTAssertEqual(calculator.receivedFiles?.map(\.filename), ["Sources/Foo.swift"])
    }
}

private final class ConstantCoverageCalculator: CoverageCalculator {
    let returnValue: Double
    private(set) var receivedFiles: [SPMCoverageFile]?

    init(returnValue: Double) {
        self.returnValue = returnValue
    }

    func calculate(files: [SPMCoverageFile]) throws -> Double {
        receivedFiles = files
        return returnValue
    }
}
#endif

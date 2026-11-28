#if os(macOS)
import Foundation
import XCTest
@testable import CodeCoverage

final class CoverageCalculatorDefaultTests: XCTestCase {
    // MARK: - Tests

    func test_calculate_empty_files_returns_zero() throws {
        // GIVEN
        let calculator = CoverageCalculatorDefault()

        // WHEN
        let result = try calculator.calculate(files: [])

        // THEN
        XCTAssertEqual(result, 0.0)
    }

    func test_calculate_single_file_returns_its_percent_rounded() throws {
        // GIVEN
        let calculator = CoverageCalculatorDefault()
        let files = try [makeFile(percent: 87.654, count: 100)]

        // WHEN
        let result = try calculator.calculate(files: files)

        // THEN
        XCTAssertEqual(result, 87.65)
    }

    func test_calculate_two_files_returns_weighted_average() throws {
        // GIVEN
        let calculator = CoverageCalculatorDefault()
        let files = try [
            makeFile(percent: 80, count: 100),
            makeFile(percent: 40, count: 100)
        ]

        // WHEN
        let result = try calculator.calculate(files: files)

        // THEN: (80 * 100 + 40 * 100) / 200 = 60.0
        XCTAssertEqual(result, 60.0)
    }

    func test_calculate_weights_by_line_count_not_file_count() throws {
        // GIVEN
        let calculator = CoverageCalculatorDefault()
        let files = try [
            makeFile(percent: 100, count: 10),
            makeFile(percent: 0, count: 90)
        ]

        // WHEN
        let result = try calculator.calculate(files: files)

        // THEN: (100 * 10 + 0 * 90) / 100 = 10.0
        XCTAssertEqual(result, 10.0)
    }

    // MARK: - Helpers

    private func makeFile(
        percent: Float,
        count: Int,
        filename: String = "Sources/Foo.swift"
    ) throws -> SPMCoverageFile {
        let json = """
        {
            "filename": "\(filename)",
            "summary": {
                "lines": {
                    "count": \(count),
                    "covered": \(count),
                    "percent": \(percent)
                }
            }
        }
        """
        let data = try XCTUnwrap(json.data(using: .utf8))
        return try JSONDecoder().decode(SPMCoverageFile.self, from: data)
    }
}
#endif

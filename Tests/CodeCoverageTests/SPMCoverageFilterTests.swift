#if os(macOS)
import Foundation
import XCTest
@testable import CodeCoverage

final class SPMCoverageFilterTests: XCTestCase {
    // MARK: - Tests

    func test_filteringFiles_notOn_keeps_only_allowlisted_filenames_and_drops_Tests_prefixed() throws {
        // GIVEN: a coverage payload covering a Sources file, a Tests file, and a .build file.
        let coverage = try makeCoverage(filenames: [
            "Sources/Foo.swift",
            "Tests/FooTests.swift",
            ".build/Generated.swift"
        ])
        let datum = try XCTUnwrap(coverage.data.first)

        // WHEN: allow-list contains both Sources/ and Tests/ entries.
        let result = datum.filteringFiles(notOn: ["Sources/Foo.swift", "Tests/FooTests.swift"])

        // THEN: only the Sources entry survives — Tests-prefixed paths are always dropped.
        XCTAssertEqual(result.files.map(\.filename), ["Sources/Foo.swift"])
    }

    func test_filteringFiles_excludedFromSearchWithPattern_drops_files_matching_default_regex() throws {
        // GIVEN
        let coverage = try makeCoverage(filenames: [
            "Sources/Foo.swift",
            "Tests/FooTests.swift",
            ".build/Generated.swift"
        ])
        let datum = try XCTUnwrap(coverage.data.first)

        // WHEN: filter with the default ignore pattern.
        let result = datum.filteringFiles(
            excludedFromSearchWithPattern: CodeCoverage.Constants.ignoreFilenameRegex
        )

        // THEN: .build and Tests paths are dropped; Sources path survives.
        XCTAssertEqual(result.files.map(\.filename), ["Sources/Foo.swift"])
    }

    func test_filteringFiles_excludedFromSearchWithPattern_keeps_all_when_pattern_matches_nothing() throws {
        // GIVEN
        let filenames = [
            "Sources/A.swift",
            "Sources/B.swift",
            "Sources/C.swift"
        ]
        let coverage = try makeCoverage(filenames: filenames)
        let datum = try XCTUnwrap(coverage.data.first)

        // WHEN: pattern that matches nothing.
        let result = datum.filteringFiles(excludedFromSearchWithPattern: "^__NEVER__")

        // THEN
        XCTAssertEqual(result.files.map(\.filename), filenames)
    }

    // MARK: - Helpers

    private func makeCoverage(filenames: [String]) throws -> SPMCoverage {
        let files = filenames
            .map { """
            {
                "filename": "\($0)",
                "summary": {
                    "lines": {
                        "count": 10,
                        "covered": 5,
                        "percent": 50.0
                    }
                }
            }
            """ }
            .joined(separator: ",")
        let json = """
        {
            "data": [
                {
                    "files": [\(files)]
                }
            ]
        }
        """
        let data = try XCTUnwrap(json.data(using: .utf8))
        return try JSONDecoder().decode(SPMCoverage.self, from: data)
    }
}
#endif

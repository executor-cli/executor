import ExecutorCore
import Path
import XCTest
@testable import XcodeBuild

// MARK: - FilterDoccArchivesUseCaseIntegrateExternalLibrary

final class FilterDoccArchivesUseCaseIntegrateExternalLibraryTests: XCTestCase {
    private var sut: FilterDoccArchivesUseCase!

    override func setUp() {
        super.setUp()
        sut = FilterDoccArchivesUseCaseIntegrateExternalLibrary()
    }

    override func tearDown() {
        sut = nil
        super.tearDown()
    }

    // MARK: - Helpers

    private func makePath(_ name: String) throws -> AbsolutePath {
        try AbsolutePath(validating: "/tmp/\(name).doccarchive")
    }

    // MARK: - No exclusions

    func test_filter_returns_all_archives_when_no_exclusions() throws {
        // GIVEN
        let archives = try [
            makePath("ModuleA"),
            makePath("ModuleB"),
            makePath("ModuleC")
        ]

        // WHEN
        let result = sut.filter(archives: archives, products: [], excludingSchemes: [])

        // THEN
        XCTAssertEqual(result.count, 3)
    }

    // MARK: - Excluding schemes directly from archives

    func test_filter_excludes_matching_scheme_from_archives() throws {
        // GIVEN
        let archives = try [
            makePath("ModuleA"),
            makePath("ModuleB"),
            makePath("ModuleC")
        ]

        // WHEN
        let result = sut.filter(archives: archives, products: [], excludingSchemes: ["ModuleB"])

        // THEN
        XCTAssertEqual(result.count, 2)
        XCTAssertTrue(result.allSatisfy { $0.basenameWithoutExt != "ModuleB" })
    }

    func test_filter_excludes_multiple_schemes_from_archives() throws {
        // GIVEN
        let archives = try [
            makePath("ModuleA"),
            makePath("ModuleB"),
            makePath("ModuleC")
        ]

        // WHEN
        let result = sut.filter(archives: archives, products: [], excludingSchemes: ["ModuleA", "ModuleC"])

        // THEN
        XCTAssertEqual(result.count, 1)
        XCTAssertEqual(result.first?.basenameWithoutExt, "ModuleB")
    }

    func test_filter_returns_empty_when_all_excluded() throws {
        // GIVEN
        let archives = try [
            makePath("ModuleA"),
            makePath("ModuleB")
        ]

        // WHEN
        let result = sut.filter(archives: archives, products: [], excludingSchemes: ["ModuleA", "ModuleB"])

        // THEN
        XCTAssertTrue(result.isEmpty)
    }

    // MARK: - Products are ignored

    func test_filter_keeps_archives_not_in_products() throws {
        // GIVEN – archives include items not in products, they should still be kept
        let archives = try [
            makePath("ModuleA"),
            makePath("ExternalLib"),
            makePath("ModuleB")
        ]
        let products = ["ModuleA", "ModuleB"]

        // WHEN
        let result = sut.filter(archives: archives, products: products, excludingSchemes: [])

        // THEN
        XCTAssertEqual(result.count, 3)
        let basenames = result.map(\.basenameWithoutExt)
        XCTAssertTrue(basenames.contains("ExternalLib"))
    }

    // MARK: - Deduplication

    func test_filter_removes_duplicates_by_basename() throws {
        // GIVEN
        let archives = try [
            AbsolutePath(validating: "/tmp/dirA/ModuleA.doccarchive"),
            AbsolutePath(validating: "/tmp/dirB/ModuleA.doccarchive"),
            AbsolutePath(validating: "/tmp/dirA/ModuleB.doccarchive")
        ]

        // WHEN
        let result = sut.filter(archives: archives, products: [], excludingSchemes: [])

        // THEN
        XCTAssertEqual(result.count, 2)
        let basenames = result.map(\.basenameWithoutExt)
        XCTAssertEqual(basenames, ["ModuleA", "ModuleB"])
    }

    func test_filter_deduplicates_before_excluding() throws {
        // GIVEN
        let archives = try [
            AbsolutePath(validating: "/tmp/dirA/ModuleA.doccarchive"),
            AbsolutePath(validating: "/tmp/dirB/ModuleA.doccarchive"),
            AbsolutePath(validating: "/tmp/dirA/ModuleB.doccarchive")
        ]

        // WHEN
        let result = sut.filter(archives: archives, products: [], excludingSchemes: ["ModuleA"])

        // THEN
        XCTAssertEqual(result.count, 1)
        XCTAssertEqual(result.first?.basenameWithoutExt, "ModuleB")
    }

    // MARK: - Edge cases

    func test_filter_returns_empty_for_empty_archives() {
        // GIVEN
        let archives: [AbsolutePath] = []

        // WHEN
        let result = sut.filter(archives: archives, products: [], excludingSchemes: ["ModuleA"])

        // THEN
        XCTAssertTrue(result.isEmpty)
    }

    func test_filter_ignores_non_matching_exclusions() throws {
        // GIVEN
        let archives = try [makePath("ModuleA")]

        // WHEN
        let result = sut.filter(archives: archives, products: [], excludingSchemes: ["NonExistent"])

        // THEN
        XCTAssertEqual(result.count, 1)
        XCTAssertEqual(result.first?.basenameWithoutExt, "ModuleA")
    }
}

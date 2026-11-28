import ExecutorCore
import Path
import XCTest
@testable import XcodeBuild

final class FilterDoccArchivesUseCaseDefaultTests: XCTestCase {
    private var sut: FilterDoccArchivesUseCase!

    override func setUp() {
        super.setUp()
        sut = FilterDoccArchivesUseCaseDefault()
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

    func test_filter_returns_archives_matching_products_when_no_exclusions() throws {
        // GIVEN
        let archives = try [
            makePath("ModuleA"),
            makePath("ModuleB"),
            makePath("ModuleC")
        ]
        let products = ["ModuleA", "ModuleB", "ModuleC"]

        // WHEN
        let result = sut.filter(archives: archives, products: products, excludingSchemes: [])

        // THEN
        XCTAssertEqual(result.count, 3)
    }

    // MARK: - Excluding schemes from products

    func test_filter_excludes_scheme_from_products_then_filters_archives() throws {
        // GIVEN
        let archives = try [
            makePath("ModuleA"),
            makePath("ModuleB"),
            makePath("ModuleC")
        ]
        let products = ["ModuleA", "ModuleB", "ModuleC"]

        // WHEN
        let result = sut.filter(archives: archives, products: products, excludingSchemes: ["ModuleB"])

        // THEN
        XCTAssertEqual(result.count, 2)
        XCTAssertTrue(result.allSatisfy { $0.basenameWithoutExt != "ModuleB" })
    }

    func test_filter_excludes_multiple_schemes() throws {
        // GIVEN
        let archives = try [
            makePath("ModuleA"),
            makePath("ModuleB"),
            makePath("ModuleC")
        ]
        let products = ["ModuleA", "ModuleB", "ModuleC"]

        // WHEN
        let result = sut.filter(
            archives: archives,
            products: products,
            excludingSchemes: ["ModuleA", "ModuleC"]
        )

        // THEN
        XCTAssertEqual(result.count, 1)
        XCTAssertEqual(result.first?.basenameWithoutExt, "ModuleB")
    }

    func test_filter_returns_empty_when_all_products_excluded() throws {
        // GIVEN
        let archives = try [
            makePath("ModuleA"),
            makePath("ModuleB")
        ]
        let products = ["ModuleA", "ModuleB"]

        // WHEN
        let result = sut.filter(
            archives: archives,
            products: products,
            excludingSchemes: ["ModuleA", "ModuleB"]
        )

        // THEN
        XCTAssertTrue(result.isEmpty)
    }

    // MARK: - Archives not in products

    func test_filter_excludes_archives_not_in_products() throws {
        // GIVEN – archive exists but is not a declared product
        let archives = try [
            makePath("ModuleA"),
            makePath("ModuleB"),
            makePath("InternalHelper")
        ]
        let products = ["ModuleA", "ModuleB"]

        // WHEN
        let result = sut.filter(archives: archives, products: products, excludingSchemes: [])

        // THEN
        XCTAssertEqual(result.count, 2)
        let basenames = result.map(\.basenameWithoutExt)
        XCTAssertTrue(basenames.contains("ModuleA"))
        XCTAssertTrue(basenames.contains("ModuleB"))
        XCTAssertFalse(basenames.contains("InternalHelper"))
    }

    // MARK: - Deduplication

    func test_filter_removes_duplicates_by_basename() throws {
        // GIVEN – same basename from different directories
        let archives = try [
            AbsolutePath(validating: "/tmp/dirA/ModuleA.doccarchive"),
            AbsolutePath(validating: "/tmp/dirB/ModuleA.doccarchive"),
            AbsolutePath(validating: "/tmp/dirA/ModuleB.doccarchive")
        ]
        let products = ["ModuleA", "ModuleB"]

        // WHEN
        let result = sut.filter(archives: archives, products: products, excludingSchemes: [])

        // THEN
        XCTAssertEqual(result.count, 2)
        let basenames = result.map(\.basenameWithoutExt)
        XCTAssertEqual(basenames, ["ModuleA", "ModuleB"])
    }

    func test_filter_deduplicates_before_excluding() throws {
        // GIVEN – duplicated ModuleA, exclude ModuleA
        let archives = try [
            AbsolutePath(validating: "/tmp/dirA/ModuleA.doccarchive"),
            AbsolutePath(validating: "/tmp/dirB/ModuleA.doccarchive"),
            AbsolutePath(validating: "/tmp/dirA/ModuleB.doccarchive")
        ]
        let products = ["ModuleA", "ModuleB"]

        // WHEN
        let result = sut.filter(archives: archives, products: products, excludingSchemes: ["ModuleA"])

        // THEN
        XCTAssertEqual(result.count, 1)
        XCTAssertEqual(result.first?.basenameWithoutExt, "ModuleB")
    }

    // MARK: - Edge cases

    func test_filter_returns_empty_for_empty_archives() {
        // GIVEN
        let archives: [AbsolutePath] = []

        // WHEN
        let result = sut.filter(archives: archives, products: ["ModuleA"], excludingSchemes: [])

        // THEN
        XCTAssertTrue(result.isEmpty)
    }

    func test_filter_returns_empty_for_empty_products() throws {
        // GIVEN
        let archives = try [makePath("ModuleA")]

        // WHEN
        let result = sut.filter(archives: archives, products: [], excludingSchemes: [])

        // THEN
        XCTAssertTrue(result.isEmpty)
    }

    func test_filter_ignores_non_matching_exclusions() throws {
        // GIVEN
        let archives = try [makePath("ModuleA")]
        let products = ["ModuleA"]

        // WHEN
        let result = sut.filter(archives: archives, products: products, excludingSchemes: ["NonExistent"])

        // THEN
        XCTAssertEqual(result.count, 1)
        XCTAssertEqual(result.first?.basenameWithoutExt, "ModuleA")
    }
}

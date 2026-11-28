import SemanticVersionKit
import XCTest
@testable import DestinationDevices

final class RuntimeVersionExtractorUseCaseTests: XCTestCase {
    private var sut: RuntimeVersionExtractorUseCaseDefault!

    override func setUpWithError() throws {
        sut = RuntimeVersionExtractorUseCaseDefault()
    }

    override func tearDownWithError() throws {
        sut = nil
    }

    // MARK: - Valid version strings (returns SemanticVersion)

    func test_semanticVersion_parses_full_semantic_version() throws {
        // WHEN
        let result = try sut.semanticVersion(for: "17.0.0")

        // THEN
        XCTAssertEqual(result.major, 17)
        XCTAssertEqual(result.minor, 0)
        XCTAssertEqual(result.patch, 0)
    }

    func test_semanticVersion_parses_major_minor_version() throws {
        // WHEN
        let result = try sut.semanticVersion(for: "17.2")

        // THEN
        XCTAssertEqual(result.major, 17)
        XCTAssertEqual(result.minor, 2)
        XCTAssertNil(result.patch)
    }

    func test_semanticVersion_parses_major_only_version() throws {
        // WHEN
        let result = try sut.semanticVersion(for: "17")

        // THEN
        XCTAssertEqual(result.major, 17)
        XCTAssertNil(result.minor)
        XCTAssertNil(result.patch)
    }

    // MARK: - Version strings with platform prefix

    func test_semanticVersion_extracts_version_from_iOS_prefix() throws {
        // WHEN
        let result = try sut.semanticVersion(for: "iOS 17.0.0")

        // THEN
        XCTAssertEqual(result.major, 17)
        XCTAssertEqual(result.minor, 0)
        XCTAssertEqual(result.patch, 0)
    }

    func test_semanticVersion_extracts_version_from_tvOS_prefix() throws {
        // WHEN
        let result = try sut.semanticVersion(for: "tvOS 17.2.1")

        // THEN
        XCTAssertEqual(result.major, 17)
        XCTAssertEqual(result.minor, 2)
        XCTAssertEqual(result.patch, 1)
    }

    func test_semanticVersion_extracts_version_from_watchOS_prefix() throws {
        // WHEN
        let result = try sut.semanticVersion(for: "watchOS 10.0.0")

        // THEN
        XCTAssertEqual(result.major, 10)
        XCTAssertEqual(result.minor, 0)
        XCTAssertEqual(result.patch, 0)
    }

    func test_semanticVersion_extracts_version_from_visionOS_prefix() throws {
        // WHEN
        let result = try sut.semanticVersion(for: "visionOS 1.0.0")

        // THEN
        XCTAssertEqual(result.major, 1)
        XCTAssertEqual(result.minor, 0)
        XCTAssertEqual(result.patch, 0)
    }

    func test_semanticVersion_extracts_version_from_macOS_prefix() throws {
        // WHEN
        let result = try sut.semanticVersion(for: "macOS 14.0.0")

        // THEN
        XCTAssertEqual(result.major, 14)
        XCTAssertEqual(result.minor, 0)
        XCTAssertEqual(result.patch, 0)
    }

    // MARK: - Edge cases with spaces

    func test_semanticVersion_handles_multiple_spaces() throws {
        // WHEN
        let result = try sut.semanticVersion(for: "iOS  17.0.0")

        // THEN
        XCTAssertEqual(result.major, 17)
        XCTAssertEqual(result.minor, 0)
        XCTAssertEqual(result.patch, 0)
    }

    func test_semanticVersion_handles_leading_space() throws {
        // WHEN
        let result = try sut.semanticVersion(for: " 17.0.0")

        // THEN
        XCTAssertEqual(result.major, 17)
        XCTAssertEqual(result.minor, 0)
        XCTAssertEqual(result.patch, 0)
    }

    // MARK: - Invalid version strings (throws error)

    func test_semanticVersion_throws_canNotDetectSemanticVersion_for_empty_string() {
        // WHEN / THEN
        XCTAssertThrowsError(try sut.semanticVersion(for: "")) { error in
            guard case let DestinationRuntimesError.canNotDetectSemanticVersion(version) = error else {
                XCTFail("Expected canNotDetectSemanticVersion error, got \(error)")
                return
            }

            XCTAssertEqual(version, "")
        }
    }

    func test_semanticVersion_throws_notValidVersionFormat_for_invalid_version() {
        // WHEN / THEN
        XCTAssertThrowsError(try sut.semanticVersion(for: "invalid")) { error in
            guard case let DestinationRuntimesError.notValidVersionFormat(version) = error else {
                XCTFail("Expected notValidVersionFormat error, got \(error)")
                return
            }

            XCTAssertEqual(version, "invalid")
        }
    }

    func test_semanticVersion_throws_notValidVersionFormat_for_platform_only() {
        // WHEN / THEN
        XCTAssertThrowsError(try sut.semanticVersion(for: "iOS")) { error in
            guard case let DestinationRuntimesError.notValidVersionFormat(version) = error else {
                XCTFail("Expected notValidVersionFormat error, got \(error)")
                return
            }

            XCTAssertEqual(version, "iOS")
        }
    }

    func test_semanticVersion_throws_notValidVersionFormat_for_platform_with_invalid_version() {
        // WHEN / THEN
        XCTAssertThrowsError(try sut.semanticVersion(for: "iOS abc")) { error in
            guard case let DestinationRuntimesError.notValidVersionFormat(version) = error else {
                XCTFail("Expected notValidVersionFormat error, got \(error)")
                return
            }

            XCTAssertEqual(version, "abc")
        }
    }

    func test_semanticVersion_throws_notValidVersionFormat_for_special_characters() {
        // WHEN / THEN
        XCTAssertThrowsError(try sut.semanticVersion(for: "v1.0.0")) { error in
            guard case let DestinationRuntimesError.notValidVersionFormat(version) = error else {
                XCTFail("Expected notValidVersionFormat error, got \(error)")
                return
            }

            XCTAssertEqual(version, "v1.0.0")
        }
    }
}

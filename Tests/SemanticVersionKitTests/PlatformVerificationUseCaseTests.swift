import XCTest
@testable import SemanticVersionKit

final class PlatformVerificationUseCaseTests: XCTestCase {
    private var sut: SemanticVersionValidationUseCaseDefault!

    override func setUpWithError() throws {
        sut = SemanticVersionValidationUseCaseDefault()
    }

    override func tearDownWithError() throws {
        sut = nil
    }

    // MARK: - isMajorVersionValid Tests

    func test_isMajorVersionValid_returns_true_when_major_versions_match() throws {
        // GIVEN
        let currentVersion = "17.0"
        let expectedVersion = "17.2"

        // WHEN
        let result = try sut.isMajorVersionValid(
            currentVersion: currentVersion,
            expectedVersion: expectedVersion
        )

        // THEN
        XCTAssertTrue(result)
    }

    func test_isMajorVersionValid_returns_true_when_both_versions_are_identical() throws {
        // GIVEN
        let currentVersion = "18.1.2"
        let expectedVersion = "18.1.2"

        // WHEN
        let result = try sut.isMajorVersionValid(
            currentVersion: currentVersion,
            expectedVersion: expectedVersion
        )

        // THEN
        XCTAssertTrue(result)
    }

    func test_isMajorVersionValid_returns_true_with_different_minor_and_patch_versions() throws {
        // GIVEN
        let currentVersion = "17.5.3"
        let expectedVersion = "17.0.0"

        // WHEN
        let result = try sut.isMajorVersionValid(
            currentVersion: currentVersion,
            expectedVersion: expectedVersion
        )

        // THEN
        XCTAssertTrue(result)
    }

    func test_isMajorVersionValid_returns_false_when_major_versions_differ() throws {
        // GIVEN
        let currentVersion = "18.0"
        let expectedVersion = "17.0"

        // WHEN
        let result = try sut.isMajorVersionValid(
            currentVersion: currentVersion,
            expectedVersion: expectedVersion
        )

        // THEN
        XCTAssertFalse(result)
    }

    func test_isMajorVersionValid_returns_false_when_current_major_is_lower() throws {
        // GIVEN
        let currentVersion = "16.4"
        let expectedVersion = "17.0"

        // WHEN
        let result = try sut.isMajorVersionValid(
            currentVersion: currentVersion,
            expectedVersion: expectedVersion
        )

        // THEN
        XCTAssertFalse(result)
    }

    func test_isMajorVersionValid_throws_error_for_invalid_current_version() throws {
        // GIVEN
        let currentVersion = "invalid"
        let expectedVersion = "17.0"

        // WHEN / THEN
        XCTAssertThrowsError(
            try sut.isMajorVersionValid(currentVersion: currentVersion, expectedVersion: expectedVersion)
        ) { error in
            guard case let SemanticVersionError.notValidVersion(version) = error else {
                XCTFail("Expected notValidVersion error, got \(error)")
                return
            }

            XCTAssertEqual(version, "invalid")
        }
    }

    func test_isMajorVersionValid_throws_error_for_invalid_expected_version() throws {
        // GIVEN
        let currentVersion = "17.0"
        let expectedVersion = "abc"

        // WHEN / THEN
        XCTAssertThrowsError(
            try sut.isMajorVersionValid(currentVersion: currentVersion, expectedVersion: expectedVersion)
        ) { error in
            guard case let SemanticVersionError.notValidVersion(version) = error else {
                XCTFail("Expected notValidVersion error, got \(error)")
                return
            }

            XCTAssertEqual(version, "abc")
        }
    }

    func test_isMajorVersionValid_throws_error_for_empty_current_version() throws {
        // GIVEN
        let currentVersion = ""
        let expectedVersion = "17.0"

        // WHEN / THEN
        XCTAssertThrowsError(
            try sut.isMajorVersionValid(currentVersion: currentVersion, expectedVersion: expectedVersion)
        ) { error in
            guard case let SemanticVersionError.notValidVersion(version) = error else {
                XCTFail("Expected notValidVersion error, got \(error)")
                return
            }

            XCTAssertEqual(version, "")
        }
    }
}

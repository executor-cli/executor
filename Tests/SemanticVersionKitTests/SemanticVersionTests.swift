import XCTest
@testable import SemanticVersionKit

final class SemanticVersionTests: XCTestCase {
    // MARK: - Initialization from String

    func test_init_with_full_version_parses_correctly() {
        // GIVEN / WHEN
        let version = SemanticVersion("17.2.1")

        // THEN
        XCTAssertNotNil(version)
        XCTAssertEqual(version?.major, 17)
        XCTAssertEqual(version?.minor, 2)
        XCTAssertEqual(version?.patch, 1)
    }

    func test_init_with_major_minor_parses_correctly() {
        // GIVEN / WHEN
        let version = SemanticVersion("17.2")

        // THEN
        XCTAssertNotNil(version)
        XCTAssertEqual(version?.major, 17)
        XCTAssertEqual(version?.minor, 2)
        XCTAssertNil(version?.patch)
    }

    func test_init_with_major_only_parses_correctly() {
        // GIVEN / WHEN
        let version = SemanticVersion("17")

        // THEN
        XCTAssertNotNil(version)
        XCTAssertEqual(version?.major, 17)
        XCTAssertNil(version?.minor)
        XCTAssertNil(version?.patch)
    }

    func test_init_with_zero_version_parses_correctly() {
        // GIVEN / WHEN
        let version = SemanticVersion("0.0.0")

        // THEN
        XCTAssertNotNil(version)
        XCTAssertEqual(version?.major, 0)
        XCTAssertEqual(version?.minor, 0)
        XCTAssertEqual(version?.patch, 0)
    }

    func test_init_with_empty_string_returns_nil() {
        // GIVEN / WHEN
        let version = SemanticVersion("")

        // THEN
        XCTAssertNil(version)
    }

    func test_init_with_invalid_string_returns_nil() {
        // GIVEN / WHEN
        let version = SemanticVersion("invalid")

        // THEN
        XCTAssertNil(version)
    }

    func test_init_with_leading_text_returns_nil() {
        // GIVEN / WHEN
        let version = SemanticVersion("v17.0.0")

        // THEN
        XCTAssertNil(version)
    }

    // MARK: - Direct Initialization

    func test_init_with_all_components() {
        // GIVEN / WHEN
        let version = SemanticVersion(major: 1, minor: 2, patch: 3)

        // THEN
        XCTAssertEqual(version.major, 1)
        XCTAssertEqual(version.minor, 2)
        XCTAssertEqual(version.patch, 3)
    }

    func test_init_with_nil_minor_and_patch() {
        // GIVEN / WHEN
        let version = SemanticVersion(major: 5, minor: nil, patch: nil)

        // THEN
        XCTAssertEqual(version.major, 5)
        XCTAssertNil(version.minor)
        XCTAssertNil(version.patch)
    }

    // MARK: - Description

    func test_description_with_full_version() {
        // GIVEN
        let version = SemanticVersion(major: 17, minor: 2, patch: 1)

        // WHEN
        let description = version.description

        // THEN
        XCTAssertEqual(description, "17.2.1")
    }

    func test_description_with_major_minor() {
        // GIVEN
        let version = SemanticVersion(major: 17, minor: 2, patch: nil)

        // WHEN
        let description = version.description

        // THEN
        XCTAssertEqual(description, "17.2")
    }

    func test_description_with_major_only() {
        // GIVEN
        let version = SemanticVersion(major: 17, minor: nil, patch: nil)

        // WHEN
        let description = version.description

        // THEN
        XCTAssertEqual(description, "17")
    }

    // MARK: - Bump Major

    func test_bumpMajor_increments_major_and_resets_others() {
        // GIVEN
        let version = SemanticVersion(major: 1, minor: 2, patch: 3)

        // WHEN
        let bumped = version.bumpMajor()

        // THEN
        XCTAssertEqual(bumped.major, 2)
        XCTAssertEqual(bumped.minor, 0)
        XCTAssertEqual(bumped.patch, 0)
    }

    func test_bumpMajor_from_zero() {
        // GIVEN
        let version = SemanticVersion(major: 0, minor: 0, patch: 0)

        // WHEN
        let bumped = version.bumpMajor()

        // THEN
        XCTAssertEqual(bumped.major, 1)
        XCTAssertEqual(bumped.minor, 0)
        XCTAssertEqual(bumped.patch, 0)
    }

    // MARK: - Bump Minor

    func test_bumpMinor_increments_minor_and_resets_patch() {
        // GIVEN
        let version = SemanticVersion(major: 1, minor: 2, patch: 3)

        // WHEN
        let bumped = version.bumpMinor()

        // THEN
        XCTAssertEqual(bumped.major, 1)
        XCTAssertEqual(bumped.minor, 3)
        XCTAssertEqual(bumped.patch, 0)
    }

    func test_bumpMinor_with_nil_minor_starts_from_zero() {
        // GIVEN
        let version = SemanticVersion(major: 1, minor: nil, patch: nil)

        // WHEN
        let bumped = version.bumpMinor()

        // THEN
        XCTAssertEqual(bumped.major, 1)
        XCTAssertEqual(bumped.minor, 1)
        XCTAssertEqual(bumped.patch, 0)
    }

    // MARK: - Bump Patch

    func test_bumpPatch_increments_patch() {
        // GIVEN
        let version = SemanticVersion(major: 1, minor: 2, patch: 3)

        // WHEN
        let bumped = version.bumpPatch()

        // THEN
        XCTAssertEqual(bumped.major, 1)
        XCTAssertEqual(bumped.minor, 2)
        XCTAssertEqual(bumped.patch, 4)
    }

    func test_bumpPatch_with_nil_patch_starts_from_zero() {
        // GIVEN
        let version = SemanticVersion(major: 1, minor: 2, patch: nil)

        // WHEN
        let bumped = version.bumpPatch()

        // THEN
        XCTAssertEqual(bumped.major, 1)
        XCTAssertEqual(bumped.minor, 2)
        XCTAssertEqual(bumped.patch, 1)
    }

    // MARK: - Comparable - Less Than

    func test_lessThan_major_comparison() {
        // GIVEN
        let v1 = SemanticVersion(major: 1, minor: 0, patch: 0)
        let v2 = SemanticVersion(major: 2, minor: 0, patch: 0)

        // THEN
        XCTAssertTrue(v1 < v2)
        XCTAssertFalse(v2 < v1)
    }

    func test_lessThan_minor_comparison() {
        // GIVEN
        let v1 = SemanticVersion(major: 1, minor: 1, patch: 0)
        let v2 = SemanticVersion(major: 1, minor: 2, patch: 0)

        // THEN
        XCTAssertTrue(v1 < v2)
        XCTAssertFalse(v2 < v1)
    }

    func test_lessThan_patch_comparison() {
        // GIVEN
        let v1 = SemanticVersion(major: 1, minor: 2, patch: 1)
        let v2 = SemanticVersion(major: 1, minor: 2, patch: 2)

        // THEN
        XCTAssertTrue(v1 < v2)
        XCTAssertFalse(v2 < v1)
    }

    func test_lessThan_equal_versions_returns_false() {
        // GIVEN
        let v1 = SemanticVersion(major: 1, minor: 2, patch: 3)
        let v2 = SemanticVersion(major: 1, minor: 2, patch: 3)

        // THEN
        XCTAssertFalse(v1 < v2)
        XCTAssertFalse(v2 < v1)
    }

    func test_lessThan_with_nil_minor_returns_false() {
        // GIVEN
        let v1 = SemanticVersion(major: 1, minor: nil, patch: nil)
        let v2 = SemanticVersion(major: 1, minor: 2, patch: 0)

        // THEN
        XCTAssertFalse(v1 < v2)
    }

    func test_lessThan_with_nil_patch_returns_false() {
        // GIVEN
        let v1 = SemanticVersion(major: 1, minor: 2, patch: nil)
        let v2 = SemanticVersion(major: 1, minor: 2, patch: 1)

        // THEN
        XCTAssertFalse(v1 < v2)
    }

    // MARK: - Comparable - Greater Than

    func test_greaterThan_major_comparison() {
        // GIVEN
        let v1 = SemanticVersion(major: 2, minor: 0, patch: 0)
        let v2 = SemanticVersion(major: 1, minor: 0, patch: 0)

        // THEN
        XCTAssertTrue(v1 > v2)
    }

    func test_greaterThan_minor_comparison() {
        // GIVEN
        let v1 = SemanticVersion(major: 1, minor: 2, patch: 0)
        let v2 = SemanticVersion(major: 1, minor: 1, patch: 0)

        // THEN
        XCTAssertTrue(v1 > v2)
    }

    func test_greaterThan_patch_comparison() {
        // GIVEN
        let v1 = SemanticVersion(major: 1, minor: 2, patch: 2)
        let v2 = SemanticVersion(major: 1, minor: 2, patch: 1)

        // THEN
        XCTAssertTrue(v1 > v2)
    }

    // MARK: - Comparable - Equality

    func test_equal_versions() {
        // GIVEN
        let v1 = SemanticVersion(major: 1, minor: 2, patch: 3)
        let v2 = SemanticVersion(major: 1, minor: 2, patch: 3)

        // THEN
        XCTAssertEqual(v1, v2)
    }

    func test_notEqual_versions() {
        // GIVEN
        let v1 = SemanticVersion(major: 1, minor: 2, patch: 3)
        let v2 = SemanticVersion(major: 1, minor: 2, patch: 4)

        // THEN
        XCTAssertNotEqual(v1, v2)
    }

    // MARK: - Comparable - Greater Than or Equal

    func test_greaterThanOrEqual_when_greater() {
        // GIVEN
        let v1 = SemanticVersion(major: 2, minor: 0, patch: 0)
        let v2 = SemanticVersion(major: 1, minor: 0, patch: 0)

        // THEN
        XCTAssertTrue(v1 >= v2)
    }

    func test_greaterThanOrEqual_when_equal() {
        // GIVEN
        let v1 = SemanticVersion(major: 1, minor: 2, patch: 3)
        let v2 = SemanticVersion(major: 1, minor: 2, patch: 3)

        // THEN
        XCTAssertTrue(v1 >= v2)
    }

    // MARK: - Comparable - Less Than or Equal

    func test_lessThanOrEqual_when_less() {
        // GIVEN
        let v1 = SemanticVersion(major: 1, minor: 0, patch: 0)
        let v2 = SemanticVersion(major: 2, minor: 0, patch: 0)

        // THEN
        XCTAssertTrue(v1 <= v2)
    }

    func test_lessThanOrEqual_when_equal() {
        // GIVEN
        let v1 = SemanticVersion(major: 1, minor: 2, patch: 3)
        let v2 = SemanticVersion(major: 1, minor: 2, patch: 3)

        // THEN
        XCTAssertTrue(v1 <= v2)
    }
}

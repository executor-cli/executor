import XCTest
@testable import DestinationDevices

final class RuntimeFilterRuleUseCaseTests: XCTestCase {
    private var sut: RuntimeFilterRuleUseCaseDefault!

    override func setUpWithError() throws {
        sut = RuntimeFilterRuleUseCaseDefault(
            versionExtractorUserCase: RuntimeVersionExtractorUseCaseDefault()
        )
    }

    override func tearDownWithError() throws {
        sut = nil
    }

    // MARK: - Version >= Runtime Version (returns true)

    func test_filter_returns_true_when_version_equals_runtime_version() {
        // GIVEN
        let runtime = makeRuntime(name: "iOS 17.0")

        // WHEN
        let result = sut.filter(runtime: runtime, version: "17.0")

        // THEN
        XCTAssertTrue(result)
    }

    func test_filter_returns_true_when_version_greater_than_runtime_major() {
        // GIVEN
        let runtime = makeRuntime(name: "iOS 16")

        // WHEN
        let result = sut.filter(runtime: runtime, version: "17")

        // THEN
        XCTAssertTrue(result)
    }

    func test_filter_returns_true_when_version_greater_than_runtime_minor() {
        // GIVEN
        let runtime = makeRuntime(name: "iOS 17.0.0")

        // WHEN
        let result = sut.filter(runtime: runtime, version: "17.2.0")

        // THEN
        XCTAssertTrue(result)
    }

    func test_filter_returns_true_when_version_greater_than_runtime_patch() {
        // GIVEN
        let runtime = makeRuntime(name: "iOS 17.0.0")

        // WHEN
        let result = sut.filter(runtime: runtime, version: "17.0.1")

        // THEN
        XCTAssertTrue(result)
    }

    func test_filter_returns_true_with_full_semantic_version() {
        // GIVEN
        let runtime = makeRuntime(name: "iOS 17.0.0")

        // WHEN
        let result = sut.filter(runtime: runtime, version: "17.0.0")

        // THEN
        XCTAssertTrue(result)
    }

    // MARK: - Version < Runtime Version (returns false)

    func test_filter_returns_false_when_version_less_than_runtime_major() {
        // GIVEN
        let runtime = makeRuntime(name: "iOS 18.0.0")

        // WHEN
        let result = sut.filter(runtime: runtime, version: "17.0.0")

        // THEN
        XCTAssertFalse(result)
    }

    func test_filter_returns_false_when_version_less_than_runtime_minor() {
        // GIVEN
        let runtime = makeRuntime(name: "iOS 17.2.0")

        // WHEN
        let result = sut.filter(runtime: runtime, version: "17.0.0")

        // THEN
        XCTAssertFalse(result)
    }

    func test_filter_returns_false_when_version_less_than_runtime_patch() {
        // GIVEN
        let runtime = makeRuntime(name: "iOS 17.0.2")

        // WHEN
        let result = sut.filter(runtime: runtime, version: "17.0.1")

        // THEN
        XCTAssertFalse(result)
    }

    // MARK: - Invalid version format (returns false)

    func test_filter_returns_false_when_version_is_invalid() {
        // GIVEN
        let runtime = makeRuntime(name: "iOS 17.0.0")

        // WHEN
        let result = sut.filter(runtime: runtime, version: "invalid")

        // THEN
        XCTAssertFalse(result)
    }

    func test_filter_returns_false_when_version_is_empty() {
        // GIVEN
        let runtime = makeRuntime(name: "iOS 17.0.0")

        // WHEN
        let result = sut.filter(runtime: runtime, version: "")

        // THEN
        XCTAssertFalse(result)
    }

    // MARK: - Invalid runtime name format (returns false)

    func test_filter_returns_false_when_runtime_name_has_no_version() {
        // GIVEN
        let runtime = makeRuntime(name: "iOS")

        // WHEN
        let result = sut.filter(runtime: runtime, version: "17.0.0")

        // THEN
        XCTAssertFalse(result)
    }

    func test_filter_returns_false_when_runtime_name_is_invalid() {
        // GIVEN
        let runtime = makeRuntime(name: "invalid-runtime")

        // WHEN
        let result = sut.filter(runtime: runtime, version: "17.0.0")

        // THEN
        XCTAssertFalse(result)
    }

    // MARK: - Different platform runtime names

    func test_filter_works_with_tvOS_runtime() {
        // GIVEN
        let runtime = makeRuntime(name: "tvOS 17.0.0")

        // WHEN
        let result = sut.filter(runtime: runtime, version: "17.0.0")

        // THEN
        XCTAssertTrue(result)
    }

    func test_filter_works_with_watchOS_runtime() {
        // GIVEN
        let runtime = makeRuntime(name: "watchOS 10.0.0")

        // WHEN
        let result = sut.filter(runtime: runtime, version: "10.0.0")

        // THEN
        XCTAssertTrue(result)
    }

    func test_filter_works_with_visionOS_runtime() {
        // GIVEN
        let runtime = makeRuntime(name: "visionOS 1.0.0")

        // WHEN
        let result = sut.filter(runtime: runtime, version: "1.0.0")

        // THEN
        XCTAssertTrue(result)
    }

    // MARK: - Version string with platform prefix

    func test_filter_parses_version_with_platform_prefix() {
        // GIVEN
        let runtime = makeRuntime(name: "iOS 17.0.0")

        // WHEN
        let result = sut.filter(runtime: runtime, version: "iOS 17.0.0")

        // THEN
        XCTAssertTrue(result)
    }

    func test_filter_parses_version_with_platform_prefix_greater() {
        // GIVEN
        let runtime = makeRuntime(name: "iOS 16.0.0")

        // WHEN
        let result = sut.filter(runtime: runtime, version: "iOS 17.0.0")

        // THEN
        XCTAssertTrue(result)
    }

    // MARK: - Factory method

    func test_make_returns_instance() {
        // WHEN
        let instance = RuntimeFilterRuleUseCaseDefault.make()

        // THEN
        XCTAssertTrue(instance is RuntimeFilterRuleUseCaseDefault)
    }
}

// MARK: - Test Helpers

extension RuntimeFilterRuleUseCaseTests {
    private func makeRuntime(name: String) -> Runtime {
        Runtime(
            bundlePath: "/path/to/runtime",
            buildversion: "21A5248v",
            platform: "iOS",
            runtimeRoot: "/path/to/root",
            identifier: "com.apple.CoreSimulator.SimRuntime.iOS-17-0",
            version: "17.0",
            isInternal: false,
            isAvailable: true,
            name: name,
            supportedDeviceTypes: []
        )
    }
}

// MARK: - RuntimeFilterRuleUseCaseMajorVersionTests

final class RuntimeFilterRuleUseCaseMajorVersionTests: XCTestCase {
    private var sut: RuntimeFilterRuleUseCaseMajorVersion!

    override func setUpWithError() throws {
        sut = RuntimeFilterRuleUseCaseMajorVersion(
            versionExtractorUserCase: RuntimeVersionExtractorUseCaseDefault()
        )
    }

    override func tearDownWithError() throws {
        sut = nil
    }

    // MARK: - Matching major version and version >= runtime (returns true)

    func test_filter_returns_true_when_major_matches_and_version_equals_runtime() {
        // GIVEN
        let runtime = makeRuntime(name: "iOS 17.0.0")

        // WHEN
        let result = sut.filter(runtime: runtime, version: "17.0.0")

        // THEN
        XCTAssertTrue(result)
    }

    func test_filter_returns_true_when_major_matches_and_version_greater_minor() {
        // GIVEN
        let runtime = makeRuntime(name: "iOS 17.0.0")

        // WHEN
        let result = sut.filter(runtime: runtime, version: "17.2.0")

        // THEN
        XCTAssertTrue(result)
    }

    func test_filter_returns_true_when_major_matches_and_version_greater_patch() {
        // GIVEN
        let runtime = makeRuntime(name: "iOS 17.0.0")

        // WHEN
        let result = sut.filter(runtime: runtime, version: "17.0.1")

        // THEN
        XCTAssertTrue(result)
    }

    func test_filter_returns_true_with_major_only_versions() {
        // GIVEN
        let runtime = makeRuntime(name: "iOS 17")

        // WHEN
        let result = sut.filter(runtime: runtime, version: "17")

        // THEN
        XCTAssertTrue(result)
    }

    // MARK: - Matching major version but version < runtime (returns false)

    func test_filter_returns_false_when_major_matches_but_version_less_than_runtime_minor() {
        // GIVEN
        let runtime = makeRuntime(name: "iOS 17.2.0")

        // WHEN
        let result = sut.filter(runtime: runtime, version: "17.0.0")

        // THEN
        XCTAssertFalse(result)
    }

    func test_filter_returns_false_when_major_matches_but_version_less_than_runtime_patch() {
        // GIVEN
        let runtime = makeRuntime(name: "iOS 17.0.2")

        // WHEN
        let result = sut.filter(runtime: runtime, version: "17.0.1")

        // THEN
        XCTAssertFalse(result)
    }

    // MARK: - Non-matching major version (returns false)

    func test_filter_returns_false_when_version_major_greater_than_runtime() {
        // GIVEN
        let runtime = makeRuntime(name: "iOS 16.0.0")

        // WHEN
        let result = sut.filter(runtime: runtime, version: "17.0.0")

        // THEN
        XCTAssertFalse(result)
    }

    func test_filter_returns_false_when_version_major_less_than_runtime() {
        // GIVEN
        let runtime = makeRuntime(name: "iOS 18.0.0")

        // WHEN
        let result = sut.filter(runtime: runtime, version: "17.0.0")

        // THEN
        XCTAssertFalse(result)
    }

    func test_filter_returns_false_when_major_differs_even_with_higher_minor() {
        // GIVEN
        let runtime = makeRuntime(name: "iOS 16.5.0")

        // WHEN
        let result = sut.filter(runtime: runtime, version: "17.0.0")

        // THEN
        XCTAssertFalse(result)
    }

    // MARK: - Invalid version format (returns false)

    func test_filter_returns_false_when_version_is_invalid() {
        // GIVEN
        let runtime = makeRuntime(name: "iOS 17.0.0")

        // WHEN
        let result = sut.filter(runtime: runtime, version: "invalid")

        // THEN
        XCTAssertFalse(result)
    }

    func test_filter_returns_false_when_version_is_empty() {
        // GIVEN
        let runtime = makeRuntime(name: "iOS 17.0.0")

        // WHEN
        let result = sut.filter(runtime: runtime, version: "")

        // THEN
        XCTAssertFalse(result)
    }

    // MARK: - Invalid runtime name format (returns false)

    func test_filter_returns_false_when_runtime_name_has_no_version() {
        // GIVEN
        let runtime = makeRuntime(name: "iOS")

        // WHEN
        let result = sut.filter(runtime: runtime, version: "17.0.0")

        // THEN
        XCTAssertFalse(result)
    }

    func test_filter_returns_false_when_runtime_name_is_invalid() {
        // GIVEN
        let runtime = makeRuntime(name: "invalid-runtime")

        // WHEN
        let result = sut.filter(runtime: runtime, version: "17.0.0")

        // THEN
        XCTAssertFalse(result)
    }

    // MARK: - Different platform runtime names with matching major

    func test_filter_works_with_tvOS_runtime_matching_major() {
        // GIVEN
        let runtime = makeRuntime(name: "tvOS 17.0.0")

        // WHEN
        let result = sut.filter(runtime: runtime, version: "17.2.0")

        // THEN
        XCTAssertTrue(result)
    }

    func test_filter_works_with_watchOS_runtime_matching_major() {
        // GIVEN
        let runtime = makeRuntime(name: "watchOS 10.0.0")

        // WHEN
        let result = sut.filter(runtime: runtime, version: "10.1.0")

        // THEN
        XCTAssertTrue(result)
    }

    func test_filter_works_with_visionOS_runtime_matching_major() {
        // GIVEN
        let runtime = makeRuntime(name: "visionOS 1.0.0")

        // WHEN
        let result = sut.filter(runtime: runtime, version: "1.0.0")

        // THEN
        XCTAssertTrue(result)
    }

    // MARK: - Version string with platform prefix

    func test_filter_parses_version_with_platform_prefix_matching_major() {
        // GIVEN
        let runtime = makeRuntime(name: "iOS 17.0.0")

        // WHEN
        let result = sut.filter(runtime: runtime, version: "iOS 17.2.0")

        // THEN
        XCTAssertTrue(result)
    }

    func test_filter_returns_false_with_platform_prefix_non_matching_major() {
        // GIVEN
        let runtime = makeRuntime(name: "iOS 16.0.0")

        // WHEN
        let result = sut.filter(runtime: runtime, version: "iOS 17.0.0")

        // THEN
        XCTAssertFalse(result)
    }

    // MARK: - Factory method

    func test_make_returns_instance() {
        // WHEN
        let instance = RuntimeFilterRuleUseCaseMajorVersion.make()

        // THEN
        XCTAssertTrue(instance is RuntimeFilterRuleUseCaseMajorVersion)
    }
}

// MARK: - Test Helpers

extension RuntimeFilterRuleUseCaseMajorVersionTests {
    private func makeRuntime(name: String) -> Runtime {
        Runtime(
            bundlePath: "/path/to/runtime",
            buildversion: "21A5248v",
            platform: "iOS",
            runtimeRoot: "/path/to/root",
            identifier: "com.apple.CoreSimulator.SimRuntime.iOS-17-0",
            version: "17.0",
            isInternal: false,
            isAvailable: true,
            name: name,
            supportedDeviceTypes: []
        )
    }
}

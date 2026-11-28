import SemanticVersionKit
import XCTest
@testable import DestinationDevices

final class DestinationRuntimesTests: XCTestCase {
    private var mockDestinationDevices: DestinationDevicesMock!
    private var mockSemanticVersionValidationUseCase: SemanticVersionValidationUseCaseMock!
    private var mockRuntimeFilterRule: RuntimeFilterRuleUseCaseMock!
    private var sut: DestinationRuntimesDefault!

    override func setUpWithError() throws {
        mockDestinationDevices = DestinationDevicesMock()
        mockSemanticVersionValidationUseCase = SemanticVersionValidationUseCaseMock()
        mockRuntimeFilterRule = RuntimeFilterRuleUseCaseMock()
        sut = DestinationRuntimesDefault(
            destinationDevices: mockDestinationDevices,
            semanticVersionValidationUseCase: mockSemanticVersionValidationUseCase,
            runtimeFilterRuleUseCase: mockRuntimeFilterRule,
            versionExtractorUserCase: RuntimeVersionExtractorUseCaseDefault()
        )
    }

    override func tearDownWithError() throws {
        mockDestinationDevices = nil
        mockSemanticVersionValidationUseCase = nil
        mockRuntimeFilterRule = nil
        sut = nil
    }

    // MARK: - getRuntimeIdentifier for macOS

    func test_getRuntimeIdentifier_macOS_with_valid_version_returns_macOS() async throws {
        // GIVEN
        mockDestinationDevices.getRunnerVersionReturnValue = "14.0"
        mockSemanticVersionValidationUseCase.isMajorVersionValidReturnValue = true

        // WHEN
        let result = try await sut.getRuntimeIdentifier(forProductFamily: .macOS, version: "14.2")

        // THEN
        XCTAssertEqual(result, "macOS")
        XCTAssertTrue(mockDestinationDevices.getRunnerVersionCalled)
        XCTAssertTrue(mockSemanticVersionValidationUseCase.isMajorVersionValidCalled)
        XCTAssertEqual(
            mockSemanticVersionValidationUseCase.isMajorVersionValidReceivedArguments?.currentVersion,
            "14.0"
        )
        XCTAssertEqual(
            mockSemanticVersionValidationUseCase.isMajorVersionValidReceivedArguments?.expectedVersion,
            "14.2"
        )
    }

    func test_getRuntimeIdentifier_macOS_with_nil_version_uses_runner_version() async throws {
        // GIVEN
        mockDestinationDevices.getRunnerVersionReturnValue = "14.0"
        mockSemanticVersionValidationUseCase.isMajorVersionValidReturnValue = true

        // WHEN
        let result = try await sut.getRuntimeIdentifier(forProductFamily: .macOS, version: nil)

        // THEN
        XCTAssertEqual(result, "macOS")
        XCTAssertEqual(
            mockSemanticVersionValidationUseCase.isMajorVersionValidReceivedArguments?.currentVersion,
            "14.0"
        )
        XCTAssertEqual(
            mockSemanticVersionValidationUseCase.isMajorVersionValidReceivedArguments?.expectedVersion,
            "14.0"
        )
    }

    func test_getRuntimeIdentifier_macOS_with_mismatched_version_throws_error() async {
        // GIVEN
        mockDestinationDevices.getRunnerVersionReturnValue = "14.0"
        mockSemanticVersionValidationUseCase.isMajorVersionValidReturnValue = false

        // WHEN / THEN
        await assertThrowsAsync {
            try await sut.getRuntimeIdentifier(forProductFamily: .macOS, version: "15.0")
        } errorHandler: { error in
            guard case let DestinationRuntimesError.canNotUseThisRunnerForThisVersion(
                productFamily,
                runnerVersion,
                version
            ) = error else {
                XCTFail("Expected canNotUseThisRunnerForThisVersion error, got \(error)")
                return
            }

            XCTAssertEqual(productFamily, .macOS)
            XCTAssertEqual(runnerVersion, "14.0")
            XCTAssertEqual(version, "15.0")
        }
    }

    func test_getRuntimeIdentifier_macOS_propagates_service_error() async {
        // GIVEN
        let expectedError = NSError(domain: "test", code: 42)
        mockDestinationDevices.getRunnerVersionThrowableError = expectedError

        // WHEN / THEN
        await assertThrowsAsync {
            try await sut.getRuntimeIdentifier(forProductFamily: .macOS, version: "14.0")
        } errorHandler: { error in
            XCTAssertEqual((error as NSError).code, 42)
        }
    }

    func test_getRuntimeIdentifier_macOS_propagates_verification_error() async {
        // GIVEN
        mockDestinationDevices.getRunnerVersionReturnValue = "14.0"
        mockSemanticVersionValidationUseCase.isMajorVersionValidThrowableError = SemanticVersionError
            .notValidVersion("invalid")

        // WHEN / THEN
        await assertThrowsAsync { try await sut.getRuntimeIdentifier(
            forProductFamily: .macOS,
            version: "invalid"
        ) } errorHandler: { error in
            guard case SemanticVersionError.notValidVersion = error else {
                XCTFail("Expected notValidVersion error, got \(error)")
                return
            }
        }
    }

    // MARK: - getRuntimeIdentifier for other platforms

    func test_getRuntimeIdentifier_iPhone_with_version_returns_matching_runtime() async throws {
        // GIVEN
        let expectedIdentifier = "com.apple.CoreSimulator.SimRuntime.iOS-17-0"
        let runtimes = [
            makeRuntime(name: "iOS 16.0", identifier: "com.apple.CoreSimulator.SimRuntime.iOS-16-0"),
            makeRuntime(name: "iOS 17.0", identifier: expectedIdentifier),
            makeRuntime(name: "iOS 18.0", identifier: "com.apple.CoreSimulator.SimRuntime.iOS-18-0")
        ]
        mockDestinationDevices.getRuntimesProductFamilyReturnValue = runtimes
        // Only match the iOS 17.0 runtime
        mockRuntimeFilterRule.filterClosure = { runtime, _ in
            runtime.name == "iOS 17.0"
        }

        // WHEN
        let result = try await sut.getRuntimeIdentifier(forProductFamily: .iPhone, version: "17.0")

        // THEN
        XCTAssertEqual(result, expectedIdentifier)
        XCTAssertTrue(mockDestinationDevices.getRuntimesProductFamilyCalled)
        XCTAssertEqual(mockDestinationDevices.getRuntimesProductFamilyReceivedProductFamily, .iPhone)
        XCTAssertTrue(mockRuntimeFilterRule.filterCalled)
    }

    func test_getRuntimeIdentifier_iPad_with_version_not_found_throws_error() async {
        // GIVEN
        let runtimes = [
            makeRuntime(name: "iOS 17.0", identifier: "com.apple.CoreSimulator.SimRuntime.iOS-17-0")
        ]
        mockDestinationDevices.getRuntimesProductFamilyReturnValue = runtimes
        // No runtimes match the filter
        mockRuntimeFilterRule.filterReturnValue = false

        // WHEN / THEN
        await assertThrowsAsync {
            try await sut.getRuntimeIdentifier(forProductFamily: .iPad, version: "99.0")
        } errorHandler: { error in
            guard case let DestinationRuntimesError.noRuntimeFoundForSpecifiedVersion(
                productFamily,
                version
            ) = error else {
                XCTFail("Expected noRuntimeFoundForSpecifiedVersion error, got \(error)")
                return
            }

            XCTAssertEqual(productFamily, .iPad)
            XCTAssertEqual(version, "99.0")
        }
    }

    func test_getRuntimeIdentifier_iPhone_with_nil_version_returns_first_runtime() async throws {
        // GIVEN
        let expectedIdentifier = "com.apple.CoreSimulator.SimRuntime.iOS-18-0"
        mockDestinationDevices.getFirstRuntimeReturnValue = makeRuntime(
            name: "iOS 18.0",
            identifier: expectedIdentifier
        )

        // WHEN
        let result = try await sut.getRuntimeIdentifier(forProductFamily: .iPhone, version: nil)

        // THEN
        XCTAssertEqual(result, expectedIdentifier)
        XCTAssertTrue(mockDestinationDevices.getFirstRuntimeCalled)
        XCTAssertEqual(mockDestinationDevices.getFirstRuntimeReceivedProductFamily, .iPhone)
    }

    func test_getRuntimeIdentifier_propagates_destinationDevices_error() async {
        // GIVEN
        let expectedError = NSError(domain: "test", code: 99)
        mockDestinationDevices.getRuntimesProductFamilyThrowableError = expectedError

        // WHEN / THEN
        await assertThrowsAsync { try await sut.getRuntimeIdentifier(
            forProductFamily: .iPhone,
            version: "17.0"
        ) } errorHandler: { error in
            XCTAssertEqual((error as NSError).code, 99)
        }
    }

    // MARK: - getFirstRuntimeIdentifier

    func test_getFirstRuntimeIdentifier_returns_first_runtime_identifier() async throws {
        // GIVEN
        let expectedIdentifier = "com.apple.CoreSimulator.SimRuntime.iOS-18-0"
        mockDestinationDevices.getFirstRuntimeReturnValue = makeRuntime(
            name: "iOS 18.0",
            identifier: expectedIdentifier
        )

        // WHEN
        let result = try await sut.getFirstRuntimeIdentifier(forProductFamily: .iPhone)

        // THEN
        XCTAssertEqual(result, expectedIdentifier)
        XCTAssertTrue(mockDestinationDevices.getFirstRuntimeCalled)
        XCTAssertEqual(mockDestinationDevices.getFirstRuntimeReceivedProductFamily, .iPhone)
    }

    func test_getFirstRuntimeIdentifier_propagates_error() async {
        // GIVEN
        let expectedError = NSError(domain: "test", code: 123)
        mockDestinationDevices.getFirstRuntimeThrowableError = expectedError

        // WHEN / THEN
        await assertThrowsAsync { try await sut.getFirstRuntimeIdentifier(forProductFamily: .iPad)
        } errorHandler: { error in
            XCTAssertEqual((error as NSError).code, 123)
        }
    }
}

// MARK: - DestinationRuntimesLinuxTests

final class DestinationRuntimesLinuxTests: XCTestCase {
    private var sut: DestinationRuntimesLinux!

    override func setUpWithError() throws {
        sut = DestinationRuntimesLinux()
    }

    override func tearDownWithError() throws {
        sut = nil
    }

    func test_getRuntimeIdentifier_throws_canNotRunOnLinux() throws {
        XCTAssertThrowsError(
            try sut.getRuntimeIdentifier(forProductFamily: .iPhone, version: "iOS 17.0")
        ) { error in
            guard case DestinationDevicesError.canNotRunOnLinux = error else {
                XCTFail("Expected canNotRunOnLinux error, got \(error)")
                return
            }
        }
    }

    func test_getRuntimeIdentifier_with_nil_version_throws_canNotRunOnLinux() throws {
        XCTAssertThrowsError(
            try sut.getRuntimeIdentifier(forProductFamily: .macOS, version: nil)
        ) { error in
            guard case DestinationDevicesError.canNotRunOnLinux = error else {
                XCTFail("Expected canNotRunOnLinux error, got \(error)")
                return
            }
        }
    }

    func test_getFirstRuntimeIdentifier_throws_canNotRunOnLinux() throws {
        XCTAssertThrowsError(try sut.getFirstRuntimeIdentifier(forProductFamily: .iPad)) { error in
            guard case DestinationDevicesError.canNotRunOnLinux = error else {
                XCTFail("Expected canNotRunOnLinux error, got \(error)")
                return
            }
        }
    }
}

// MARK: - Test Helpers

extension DestinationRuntimesTests {
    private func makeRuntime(
        name: String = "iOS 18.0",
        identifier: String = "com.apple.CoreSimulator.SimRuntime.iOS-18-0"
    ) -> Runtime {
        Runtime(
            bundlePath: "/path/to/runtime",
            buildversion: "21A5248v",
            platform: "iOS",
            runtimeRoot: "/path/to/root",
            identifier: identifier,
            version: "18.0",
            isInternal: false,
            isAvailable: true,
            name: name,
            supportedDeviceTypes: []
        )
    }
}

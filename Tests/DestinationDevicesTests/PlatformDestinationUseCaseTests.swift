import XCTest
@testable import DestinationDevices

final class PlatformDestinationUseCaseTests: XCTestCase {
    private var mockSimulator: DestinationSimulatorMock!
    private var sut: PlatformDestinationUseCaseDefault!

    override func setUpWithError() throws {
        mockSimulator = DestinationSimulatorMock()
        sut = PlatformDestinationUseCaseDefault(destinationSimulator: mockSimulator)
    }

    override func tearDownWithError() throws {
        mockSimulator = nil
        sut = nil
    }

    // MARK: - destination(forPlatform:isGeneric:) Tests

    func test_destination_isGeneric_true_returns_generic_platform_string() async throws {
        // GIVEN
        let platform = Platform.iOS

        // WHEN
        let result = try await sut.destination(forPlatform: platform, isGeneric: true)

        // THEN
        XCTAssertEqual(result, "generic/platform=iOS")
        XCTAssertFalse(mockSimulator.getSimulatorForCalled)
    }

    func test_destination_isGeneric_true_returns_generic_string_for_all_platforms() async throws {
        // GIVEN / WHEN / THEN
        for platform in [Platform.iOS, .iPadOS, .watchOS, .tvOS, .macOS] {
            let destination = try await sut.destination(forPlatform: platform, isGeneric: true)
            XCTAssertEqual(destination, "generic/platform=\(platform.rawValue)")
        }
    }

    func test_destination_isGeneric_false_with_iOS_returns_simulator_id() async throws {
        // GIVEN
        let expectedUDID = "IPHONE-UDID-12345"
        mockSimulator.getSimulatorForReturnValue = expectedUDID

        // WHEN
        let result = try await sut.destination(forPlatform: .iOS, isGeneric: false)

        // THEN
        XCTAssertEqual(result, "id=IPHONE-UDID-12345")
        XCTAssertTrue(mockSimulator.getSimulatorForCalled)
        XCTAssertEqual(mockSimulator.getSimulatorForReceivedType, .iPhone)
    }

    func test_destination_isGeneric_false_with_iPadOS_returns_simulator_id() async throws {
        // GIVEN
        let expectedUDID = "IPAD-UDID-67890"
        mockSimulator.getSimulatorForReturnValue = expectedUDID

        // WHEN
        let result = try await sut.destination(forPlatform: .iPadOS, isGeneric: false)

        // THEN
        XCTAssertEqual(result, "id=IPAD-UDID-67890")
        XCTAssertEqual(mockSimulator.getSimulatorForReceivedType, .iPad)
    }

    func test_destination_isGeneric_false_with_watchOS_returns_simulator_id() async throws {
        // GIVEN
        let expectedUDID = "WATCH-UDID-11111"
        mockSimulator.getSimulatorForReturnValue = expectedUDID

        // WHEN
        let result = try await sut.destination(forPlatform: .watchOS, isGeneric: false)

        // THEN
        XCTAssertEqual(result, "id=WATCH-UDID-11111")
        XCTAssertEqual(mockSimulator.getSimulatorForReceivedType, .appleWatch)
    }

    func test_destination_isGeneric_false_with_tvOS_returns_simulator_id() async throws {
        // GIVEN
        let expectedUDID = "TV-UDID-22222"
        mockSimulator.getSimulatorForReturnValue = expectedUDID

        // WHEN
        let result = try await sut.destination(forPlatform: .tvOS, isGeneric: false)

        // THEN
        XCTAssertEqual(result, "id=TV-UDID-22222")
        XCTAssertEqual(mockSimulator.getSimulatorForReceivedType, .appleTv)
    }

    func test_destination_isGeneric_false_with_macOS_returns_platform_macOS() async throws {
        // GIVEN / WHEN
        let result = try await sut.destination(forPlatform: .macOS, isGeneric: false)

        // THEN
        XCTAssertEqual(result, "platform=macOS")
        XCTAssertFalse(mockSimulator.getSimulatorForCalled)
    }

    func test_destination_isGeneric_false_propagates_simulator_error() async {
        // GIVEN
        let expectedError = NSError(domain: "test", code: 42)
        mockSimulator.getSimulatorForThrowableError = expectedError

        // WHEN / THEN
        await assertThrowsAsync { try await sut.destination(forPlatform: .iOS, isGeneric: false)
        } errorHandler: { error in
            XCTAssertEqual((error as NSError).code, 42)
        }
    }

    // MARK: - destination(forPlatform:deviceName:runtimeName:) Tests

    func test_destination_with_deviceName_and_runtimeName_returns_simulator_id() async throws {
        // GIVEN
        let expectedUDID = "DEVICE-SPECIFIC-UDID"
        let deviceName = try XCTUnwrap(DeviceName(rawValue: "iPhone 15 Pro"))
        let runtimeName = "iOS 17.0"
        mockSimulator.getSimulatorForDeviceNameReturnValue = expectedUDID

        // WHEN
        let result = try await sut.destination(
            forPlatform: .iOS,
            deviceName: deviceName,
            runtimeName: runtimeName
        )

        // THEN
        XCTAssertEqual(result, "id=DEVICE-SPECIFIC-UDID")
        XCTAssertTrue(mockSimulator.getSimulatorForDeviceNameCalled)
        XCTAssertEqual(mockSimulator.getSimulatorForDeviceNameReceivedArguments?.type, .iPhone)
        XCTAssertEqual(mockSimulator.getSimulatorForDeviceNameReceivedArguments?.deviceName, deviceName)
        XCTAssertEqual(mockSimulator.getSimulatorForDeviceNameReceivedArguments?.runtimeName, runtimeName)
    }

    func test_destination_with_deviceName_only_returns_simulator_id() async throws {
        // GIVEN
        let expectedUDID = "DEVICE-UDID-NO-RUNTIME"
        let deviceName = try XCTUnwrap(DeviceName(rawValue: "iPad Pro"))
        mockSimulator.getSimulatorForDeviceNameReturnValue = expectedUDID

        // WHEN
        let result = try await sut.destination(
            forPlatform: .iPadOS,
            deviceName: deviceName,
            runtimeName: nil
        )

        // THEN
        XCTAssertEqual(result, "id=DEVICE-UDID-NO-RUNTIME")
        XCTAssertTrue(mockSimulator.getSimulatorForDeviceNameCalled)
        XCTAssertEqual(mockSimulator.getSimulatorForDeviceNameReceivedArguments?.type, .iPad)
        XCTAssertEqual(mockSimulator.getSimulatorForDeviceNameReceivedArguments?.deviceName, deviceName)
        XCTAssertNil(mockSimulator.getSimulatorForDeviceNameReceivedArguments?.runtimeName)
    }

    func test_destination_without_deviceName_calls_simulator_with_nil_deviceName() async throws {
        // GIVEN
        let expectedUDID = "DEFAULT-SIMULATOR-UDID"
        mockSimulator.getSimulatorForDeviceNameReturnValue = expectedUDID

        // WHEN
        let result = try await sut.destination(
            forPlatform: .iOS,
            deviceName: nil,
            runtimeName: nil
        )

        // THEN
        XCTAssertEqual(result, "id=DEFAULT-SIMULATOR-UDID")
        XCTAssertTrue(mockSimulator.getSimulatorForDeviceNameCalled)
        XCTAssertEqual(mockSimulator.getSimulatorForDeviceNameReceivedArguments?.type, .iPhone)
        XCTAssertNil(mockSimulator.getSimulatorForDeviceNameReceivedArguments?.deviceName)
        XCTAssertNil(mockSimulator.getSimulatorForDeviceNameReceivedArguments?.runtimeName)
    }

    func test_destination_without_deviceName_with_runtimeName() async throws {
        // GIVEN
        let expectedUDID = "RUNTIME-SPECIFIC-UDID"
        mockSimulator.getSimulatorForDeviceNameReturnValue = expectedUDID

        // WHEN
        let result = try await sut.destination(
            forPlatform: .watchOS,
            deviceName: nil,
            runtimeName: "watchOS 10.0"
        )

        // THEN
        XCTAssertEqual(result, "id=RUNTIME-SPECIFIC-UDID")
        XCTAssertTrue(mockSimulator.getSimulatorForDeviceNameCalled)
        XCTAssertEqual(mockSimulator.getSimulatorForDeviceNameReceivedArguments?.type, .appleWatch)
        XCTAssertNil(mockSimulator.getSimulatorForDeviceNameReceivedArguments?.deviceName)
        XCTAssertEqual(mockSimulator.getSimulatorForDeviceNameReceivedArguments?.runtimeName, "watchOS 10.0")
    }

    func test_destination_with_macOS_returns_platform_prefix() async throws {
        // GIVEN
        let expectedResult = "macOS"
        mockSimulator.getSimulatorForDeviceNameReturnValue = expectedResult

        // WHEN
        let result = try await sut.destination(
            forPlatform: .macOS,
            deviceName: nil,
            runtimeName: "macOS 14.0"
        )

        // THEN
        XCTAssertEqual(result, "platform=macOS")
        XCTAssertTrue(mockSimulator.getSimulatorForDeviceNameCalled)
        XCTAssertEqual(mockSimulator.getSimulatorForDeviceNameReceivedArguments?.type, .macOS)
        XCTAssertNil(mockSimulator.getSimulatorForDeviceNameReceivedArguments?.deviceName)
        XCTAssertEqual(mockSimulator.getSimulatorForDeviceNameReceivedArguments?.runtimeName, "macOS 14.0")
    }

    func test_destination_with_macOS_and_deviceName_returns_platform_prefix() async throws {
        // GIVEN
        let expectedResult = "macOS"
        let deviceName = try XCTUnwrap(DeviceName(rawValue: "Mac"))
        mockSimulator.getSimulatorForDeviceNameReturnValue = expectedResult

        // WHEN
        let result = try await sut.destination(
            forPlatform: .macOS,
            deviceName: deviceName,
            runtimeName: nil
        )

        // THEN
        XCTAssertEqual(result, "platform=macOS")
        XCTAssertTrue(mockSimulator.getSimulatorForDeviceNameCalled)
        XCTAssertEqual(mockSimulator.getSimulatorForDeviceNameReceivedArguments?.type, .macOS)
        XCTAssertEqual(mockSimulator.getSimulatorForDeviceNameReceivedArguments?.deviceName, deviceName)
    }

    func test_destination_with_deviceName_propagates_simulator_error() async throws {
        // GIVEN
        let deviceName = try XCTUnwrap(DeviceName(rawValue: "iPhone 15"))
        let expectedError = NSError(domain: "test", code: 99)
        mockSimulator.getSimulatorForDeviceNameThrowableError = expectedError

        // WHEN / THEN
        await assertThrowsAsync {
            try await sut.destination(
                forPlatform: .iOS,
                deviceName: deviceName,
                runtimeName: nil
            )
        } errorHandler: { error in
            XCTAssertEqual((error as NSError).code, 99)
        }
    }

    func test_destination_without_deviceName_propagates_simulator_error() async {
        // GIVEN
        let expectedError = NSError(domain: "test", code: 123)
        mockSimulator.getSimulatorForDeviceNameThrowableError = expectedError

        // WHEN / THEN
        await assertThrowsAsync {
            try await sut.destination(
                forPlatform: .tvOS,
                deviceName: nil,
                runtimeName: nil
            )
        } errorHandler: { error in
            XCTAssertEqual((error as NSError).code, 123)
        }
    }
}

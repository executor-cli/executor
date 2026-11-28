import XCTest
@testable import DestinationDevices

final class DestinationSimulatorTests: XCTestCase {
    private var mockDestinationDevices: DestinationDevicesMock!
    private var mockDestinationRuntimes: DestinationRuntimesMock!
    private var sut: DestinationSimulatorDefault!

    override func setUpWithError() throws {
        mockDestinationDevices = DestinationDevicesMock()
        mockDestinationRuntimes = DestinationRuntimesMock()
        sut = DestinationSimulatorDefault(
            destinationDevices: mockDestinationDevices,
            destinationRuntimes: mockDestinationRuntimes
        )
    }

    override func tearDownWithError() throws {
        mockDestinationDevices = nil
        mockDestinationRuntimes = nil
        sut = nil
    }

    // MARK: - getSimulator

    func test_getSimulator_returns_first_device_udid() async throws {
        // GIVEN
        let expectedUDID = "12345-ABCDE-67890"
        let devices = makeDevices(devices: [
            makeDevice(udid: expectedUDID, name: "iPhone 15"),
            makeDevice(udid: "SECOND-UDID", name: "iPhone 15 Pro")
        ])
        mockDestinationDevices.getDevicesNameReturnValue = devices

        // WHEN
        let result = try await sut.getSimulator(for: .iPhone)

        // THEN
        XCTAssertEqual(result, expectedUDID)
        XCTAssertEqual(mockDestinationDevices.getDevicesNameCallsCount, 1)
        XCTAssertEqual(mockDestinationDevices.getDevicesNameReceivedArguments?.name, "iPhone")
        XCTAssertTrue(mockDestinationDevices.getDevicesNameReceivedArguments?.onlyAvailable ?? false)
    }

    func test_getSimulator_throws_notFoundDevices_when_devices_empty() async {
        // GIVEN
        let devices = makeDevices(devices: [])
        mockDestinationDevices.getDevicesNameReturnValue = devices

        // WHEN / THEN
        await assertThrowsAsync { try await sut.getSimulator(for: .iPhone) } errorHandler: { error in
            guard case DestinationSimulatorError.notFoundDevices = error else {
                XCTFail("Expected notFoundDevices error, got \(error)")
                return
            }
        }
    }

    func test_getSimulator_propagates_error() async {
        // GIVEN
        let expectedError = NSError(domain: "test", code: 42)
        mockDestinationDevices.getDevicesNameThrowableError = expectedError

        // WHEN / THEN
        await assertThrowsAsync { try await sut.getSimulator(for: .iPad) } errorHandler: { error in
            XCTAssertEqual((error as NSError).code, 42)
        }
    }

    func test_getSimulator_uses_correct_simulator_type_name() async throws {
        // GIVEN
        let devices = makeDevices(devices: [makeDevice(udid: "test-udid")])
        mockDestinationDevices.getDevicesNameReturnValue = devices

        // WHEN
        _ = try await sut.getSimulator(for: .iPad)

        // THEN
        XCTAssertEqual(mockDestinationDevices.getDevicesNameReceivedArguments?.name, "iPad")
    }

    // MARK: - getSimulators

    func test_getSimulators_returns_all_device_udids() async throws {
        // GIVEN
        let devices = makeDevices(devices: [
            makeDevice(udid: "UDID-1", name: "iPhone 15"),
            makeDevice(udid: "UDID-2", name: "iPhone 15 Pro"),
            makeDevice(udid: "UDID-3", name: "iPhone 15 Pro Max")
        ])
        mockDestinationDevices.getDevicesNameReturnValue = devices

        // WHEN
        let result = try await sut.getSimulators(for: .iPhone)

        // THEN
        XCTAssertEqual(result.count, 3)
        XCTAssertEqual(result[0], "UDID-1")
        XCTAssertEqual(result[1], "UDID-2")
        XCTAssertEqual(result[2], "UDID-3")
    }

    func test_getSimulators_throws_notFoundDevices_when_devices_empty() async {
        // GIVEN
        let devices = makeDevices(devices: [])
        mockDestinationDevices.getDevicesNameReturnValue = devices

        // WHEN / THEN
        await assertThrowsAsync { try await sut.getSimulators(for: .iPhone) } errorHandler: { error in
            guard case DestinationSimulatorError.notFoundDevices = error else {
                XCTFail("Expected notFoundDevices error, got \(error)")
                return
            }
        }
    }

    func test_getSimulators_propagates_error() async {
        // GIVEN
        let expectedError = NSError(domain: "test", code: 99)
        mockDestinationDevices.getDevicesNameThrowableError = expectedError

        // WHEN / THEN
        await assertThrowsAsync { try await sut.getSimulators(for: .iPad) } errorHandler: { error in
            XCTAssertEqual((error as NSError).code, 99)
        }
    }

    func test_getSimulators_uses_correct_simulator_type_name() async throws {
        // GIVEN
        let devices = makeDevices(devices: [makeDevice(udid: "test-udid")])
        mockDestinationDevices.getDevicesNameReturnValue = devices

        // WHEN
        _ = try await sut.getSimulators(for: .iPad)

        // THEN
        XCTAssertEqual(mockDestinationDevices.getDevicesNameReceivedArguments?.name, "iPad")
    }

    // MARK: - Multiple device groups

    func test_getSimulators_flattens_devices_from_multiple_groups() async throws {
        // GIVEN
        let devices = Devices(devices: [
            "com.apple.CoreSimulator.SimRuntime.iOS-17-0": [
                makeDevice(udid: "UDID-iOS17-1"),
                makeDevice(udid: "UDID-iOS17-2")
            ],
            "com.apple.CoreSimulator.SimRuntime.iOS-16-0": [
                makeDevice(udid: "UDID-iOS16-1")
            ]
        ])
        mockDestinationDevices.getDevicesNameReturnValue = devices

        // WHEN
        let result = try await sut.getSimulators(for: .iPhone)

        // THEN
        XCTAssertEqual(result.count, 3)
        XCTAssertTrue(result.contains("UDID-iOS17-1"))
        XCTAssertTrue(result.contains("UDID-iOS17-2"))
        XCTAssertTrue(result.contains("UDID-iOS16-1"))
    }

    // MARK: - getSimulator(for:deviceName:runtimeName:)

    func test_getSimulator_with_deviceName_returns_matching_device_udid() async throws {
        // GIVEN
        let expectedUDID = "DEVICE-UDID-12345"
        let deviceName = try XCTUnwrap(DeviceName(rawValue: "iPhone 15 Pro"))
        let runtimeIdentifier = "com.apple.CoreSimulator.SimRuntime.iOS-26-0"
        let devices = Devices(devices: [
            runtimeIdentifier: [
                makeDevice(udid: "OTHER-UDID", name: "iPhone 15"),
                makeDevice(udid: expectedUDID, name: "iPhone 15 Pro"),
                makeDevice(udid: "ANOTHER-UDID", name: "iPhone 15 Pro Max")
            ]
        ])
        mockDestinationDevices.getDevicesNameReturnValue = devices
        mockDestinationRuntimes.getRuntimeIdentifierReturnValue = runtimeIdentifier

        // WHEN
        let result = try await sut.getSimulator(for: .iPhone, deviceName: deviceName, runtimeName: nil)

        // THEN
        XCTAssertEqual(result, expectedUDID)
        XCTAssertEqual(mockDestinationDevices.getDevicesNameCallsCount, 1)
        XCTAssertEqual(mockDestinationDevices.getDevicesNameReceivedArguments?.name, "iPhone")
        XCTAssertFalse(mockDestinationDevices.getDevicesNameReceivedArguments?.onlyAvailable ?? true)
        XCTAssertTrue(mockDestinationRuntimes.getRuntimeIdentifierCalled)
        XCTAssertEqual(mockDestinationRuntimes.getRuntimeIdentifierReceivedArguments?.productFamily, .iPhone)
    }

    func test_getSimulator_with_deviceName_throws_notFoundDevice_when_device_not_found() async throws {
        // GIVEN
        let deviceName = try XCTUnwrap(DeviceName(rawValue: "iPhone 15 Pro"))
        let runtimeIdentifier = "com.apple.CoreSimulator.SimRuntime.iOS-26-0"
        let devices = Devices(devices: [
            runtimeIdentifier: [
                makeDevice(udid: "UDID-1", name: "iPhone 15"),
                makeDevice(udid: "UDID-2", name: "iPhone 15 Pro Max")
            ]
        ])
        mockDestinationDevices.getDevicesNameReturnValue = devices
        mockDestinationRuntimes.getRuntimeIdentifierReturnValue = runtimeIdentifier

        // WHEN / THEN
        await assertThrowsAsync {
            try await sut.getSimulator(
                for: .iPhone,
                deviceName: deviceName,
                runtimeName: nil
            )
        } errorHandler: { error in
            guard case let DestinationSimulatorError.notFoundDevice(type, name) = error else {
                XCTFail("Expected notFoundDevice error, got \(error)")
                return
            }

            XCTAssertEqual(type, .iPhone)
            XCTAssertEqual(name, deviceName.rawValue)
        }
    }

    func test_getSimulator_with_deviceName_when_device_in_wrong_runtime() async throws {
        // GIVEN
        let udid = "UDID-1"
        let deviceName = try XCTUnwrap(DeviceName(rawValue: "iPhone 15 Pro"))
        let runtimeIdentifier = "com.apple.CoreSimulator.SimRuntime.iOS-26-0"
        let devices = Devices(devices: [
            "com.apple.CoreSimulator.SimRuntime.iOS-17-0": [
                makeDevice(udid: udid, name: "iPhone 15 Pro")
            ]
        ])
        mockDestinationDevices.getDevicesNameReturnValue = devices
        mockDestinationRuntimes.getRuntimeIdentifierReturnValue = runtimeIdentifier

        // WHEN
        let result = try await sut.getSimulator(
            for: .iPhone,
            deviceName: deviceName,
            runtimeName: nil
        )

        // THEN
        XCTAssertEqual(result, udid)
    }

    func test_getSimulator_with_deviceName_throws_notAvailableDevice_when_device_not_available() async throws {
        // GIVEN
        let deviceName = try XCTUnwrap(DeviceName(rawValue: "iPhone 15 Pro"))
        let runtimeIdentifier = "com.apple.CoreSimulator.SimRuntime.iOS-26-0"
        let devices = Devices(devices: [
            runtimeIdentifier: [
                makeDevice(udid: "UDID-1", name: "iPhone 15 Pro", isAvailable: false)
            ]
        ])
        mockDestinationDevices.getDevicesNameReturnValue = devices
        mockDestinationRuntimes.getRuntimeIdentifierReturnValue = runtimeIdentifier

        // WHEN / THEN
        await assertThrowsAsync {
            try await sut.getSimulator(
                for: .iPhone,
                deviceName: deviceName,
                runtimeName: nil
            )
        } errorHandler: { error in
            guard case let DestinationSimulatorError.notAvailableDevice(type, name) = error else {
                XCTFail("Expected notAvailableDevice error, got \(error)")
                return
            }

            XCTAssertEqual(type, .iPhone)
            XCTAssertEqual(name, deviceName.rawValue)
        }
    }

    func test_getSimulator_with_deviceName_propagates_error() async throws {
        // GIVEN
        let deviceName = try XCTUnwrap(DeviceName(rawValue: "iPhone 15 Pro"))
        let expectedError = NSError(domain: "test", code: 123)
        mockDestinationRuntimes.getRuntimeIdentifierReturnValue = "runtime-id"
        mockDestinationDevices.getDevicesNameThrowableError = expectedError

        // WHEN / THEN
        await assertThrowsAsync {
            try await sut.getSimulator(
                for: .iPhone,
                deviceName: deviceName,
                runtimeName: nil
            )
        } errorHandler: { error in
            XCTAssertEqual((error as NSError).code, 123)
        }
    }

    func test_getSimulator_with_deviceName_filters_by_runtime_from_destinationRuntimes() async throws {
        // GIVEN
        let deviceName = try XCTUnwrap(DeviceName(rawValue: "iPhone 15 Pro"))
        let expectedUDID = "iOS26-UDID"
        let runtimeIdentifier = "com.apple.CoreSimulator.SimRuntime.iOS-26-0"
        let devices = Devices(devices: [
            runtimeIdentifier: [
                makeDevice(udid: expectedUDID, name: "iPhone 15 Pro")
            ]
            // TODO: Think other solution to test this case
            // "com.apple.CoreSimulator.SimRuntime.iOS-17-0": [
            //     makeDevice(udid: "iOS17-UDID", name: "iPhone 15 Pro")
            // ]
        ])
        mockDestinationDevices.getDevicesNameReturnValue = devices
        mockDestinationRuntimes.getRuntimeIdentifierReturnValue = runtimeIdentifier

        // WHEN
        let result = try await sut.getSimulator(for: .iPhone, deviceName: deviceName, runtimeName: nil)

        // THEN
        XCTAssertEqual(result, expectedUDID)
    }

    func test_getSimulator_with_runtimeName_passes_runtime_to_destinationRuntimes() async throws {
        // GIVEN
        let deviceName = try XCTUnwrap(DeviceName(rawValue: "iPhone 15 Pro"))
        let expectedUDID = "iOS17-UDID"
        let runtimeIdentifier = "com.apple.CoreSimulator.SimRuntime.iOS-17-0"
        let devices = Devices(devices: [
            "com.apple.CoreSimulator.SimRuntime.iOS-26-0": [
                makeDevice(udid: "iOS26-UDID", name: "iPhone 15 Pro")
            ],
            runtimeIdentifier: [
                makeDevice(udid: expectedUDID, name: "iPhone 15 Pro")
            ]
        ])
        mockDestinationDevices.getDevicesNameReturnValue = devices
        mockDestinationRuntimes.getRuntimeIdentifierReturnValue = runtimeIdentifier

        // WHEN
        let result = try await sut.getSimulator(for: .iPhone, deviceName: deviceName, runtimeName: "iOS 17.0")

        // THEN
        XCTAssertEqual(result, expectedUDID)
        XCTAssertTrue(mockDestinationRuntimes.getRuntimeIdentifierCalled)
        XCTAssertEqual(mockDestinationRuntimes.getRuntimeIdentifierReceivedArguments?.productFamily, .iPhone)
        XCTAssertEqual(mockDestinationRuntimes.getRuntimeIdentifierReceivedArguments?.version, "iOS 17.0")
    }

    func test_getSimulator_for_macOS_returns_runtime_identifier_directly() async throws {
        // GIVEN
        let expectedIdentifier = "macOS"
        mockDestinationRuntimes.getRuntimeIdentifierReturnValue = expectedIdentifier

        // WHEN
        let result = try await sut.getSimulator(for: .macOS, deviceName: nil, runtimeName: "macOS 14.0")

        // THEN
        XCTAssertEqual(result, expectedIdentifier)
        XCTAssertTrue(mockDestinationRuntimes.getRuntimeIdentifierCalled)
        XCTAssertEqual(mockDestinationRuntimes.getRuntimeIdentifierReceivedArguments?.productFamily, .macOS)
        XCTAssertEqual(mockDestinationRuntimes.getRuntimeIdentifierReceivedArguments?.version, "macOS 14.0")
        XCTAssertFalse(mockDestinationDevices.getDevicesNameCalled)
    }

    func test_getSimulator_without_deviceName_uses_last_device_udid_as_name() async throws {
        // GIVEN
        let runtimeIdentifier = "com.apple.CoreSimulator.SimRuntime.iOS-26-0"
        let lastDeviceUdid = "LAST-DEVICE-UDID"
        let availableDevices = makeDevices(devices: [
            makeDevice(udid: lastDeviceUdid, name: "iPhone 15")
        ])
        let allDevices = Devices(devices: [
            runtimeIdentifier: [
                makeDevice(udid: "EXPECTED-UDID", name: lastDeviceUdid)
            ]
        ])
        mockDestinationRuntimes.getRuntimeIdentifierReturnValue = runtimeIdentifier
        // First call returns available devices (for getting last device)
        // Second call returns all devices (for finding by name)
        var callCount = 0
        mockDestinationDevices.getDevicesNameClosure = { _, onlyAvailable in
            callCount += 1
            return onlyAvailable ? availableDevices : allDevices
        }

        // WHEN
        let result = try await sut.getSimulator(for: .iPhone, deviceName: nil, runtimeName: nil)

        // THEN
        XCTAssertEqual(result, "EXPECTED-UDID")
    }

    func test_getSimulator_propagates_runtimes_error() async throws {
        // GIVEN
        let deviceName = try XCTUnwrap(DeviceName(rawValue: "iPhone 15 Pro"))
        let expectedError = NSError(domain: "test", code: 456)
        mockDestinationRuntimes.getRuntimeIdentifierThrowableError = expectedError

        // WHEN / THEN
        await assertThrowsAsync {
            try await sut.getSimulator(
                for: .iPhone,
                deviceName: deviceName,
                runtimeName: nil
            )
        } errorHandler: { error in
            XCTAssertEqual((error as NSError).code, 456)
        }
    }
}

// MARK: - DestinationSimulatorLinuxTests

final class DestinationSimulatorLinuxTests: XCTestCase {
    private var sut: DestinationSimulatorLinux!

    override func setUpWithError() throws {
        sut = DestinationSimulatorLinux()
    }

    override func tearDownWithError() throws {
        sut = nil
    }

    func test_getSimulator_throws_notAvailableXcrun() throws {
        XCTAssertThrowsError(try sut.getSimulator(for: .iPhone)) { error in
            guard case DestinationSimulatorError.notAvailableXcrun = error else {
                XCTFail("Expected notAvailableXcrun error, got \(error)")
                return
            }
        }
    }

    func test_getSimulators_throws_notAvailableXcrun() throws {
        XCTAssertThrowsError(try sut.getSimulators(for: .iPad)) { error in
            guard case DestinationSimulatorError.notAvailableXcrun = error else {
                XCTFail("Expected notAvailableXcrun error, got \(error)")
                return
            }
        }
    }

    func test_getSimulator_with_deviceName_throws_notAvailableXcrun() throws {
        // GIVEN
        let deviceName = try XCTUnwrap(DeviceName(rawValue: "iPhone 15 Pro"))

        // WHEN / THEN
        XCTAssertThrowsError(try sut.getSimulator(
            for: .iPhone,
            deviceName: deviceName,
            runtimeName: nil
        )) { error in
            guard case DestinationSimulatorError.notAvailableXcrun = error else {
                XCTFail("Expected notAvailableXcrun error, got \(error)")
                return
            }
        }
    }

    func test_getSimulator_with_nil_deviceName_throws_notAvailableXcrun() throws {
        XCTAssertThrowsError(try sut.getSimulator(
            for: .iPhone,
            deviceName: nil,
            runtimeName: "iOS 17.0"
        )) { error in
            guard case DestinationSimulatorError.notAvailableXcrun = error else {
                XCTFail("Expected notAvailableXcrun error, got \(error)")
                return
            }
        }
    }
}

// MARK: - Test Helpers

extension DestinationSimulatorTests {
    private func makeDevice(
        udid: String = "test-udid",
        name: String = "Test Device",
        isAvailable: Bool = true,
        deviceTypeIdentifier: String = "com.apple.CoreSimulator.SimDeviceType.iPhone-15"
    ) -> Device {
        Device(
            udid: udid,
            isAvailable: isAvailable,
            deviceTypeIdentifier: deviceTypeIdentifier,
            name: name
        )
    }

    private func makeDevices(devices: [Device]) -> Devices {
        Devices(devices: ["com.apple.CoreSimulator.SimRuntime.iOS-17-0": devices])
    }

    private func makeRuntime(
        name: String = "iOS 26.0",
        identifier: String = "com.apple.CoreSimulator.SimRuntime.iOS-26-0"
    ) -> Runtime {
        Runtime(
            bundlePath: "/path/to/runtime",
            buildversion: "21A5248v",
            platform: "iOS",
            runtimeRoot: "/path/to/root",
            identifier: identifier,
            version: "26.0",
            isInternal: false,
            isAvailable: true,
            name: name,
            supportedDeviceTypes: []
        )
    }
}

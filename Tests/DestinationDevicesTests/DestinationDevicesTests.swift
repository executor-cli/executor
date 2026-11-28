import XCTest
@testable import DestinationDevices

final class DestinationDevicesTests: XCTestCase {
    private var mockService: MockDevicesService!
    private var sut: DestinationDevicesDefault!

    override func setUpWithError() throws {
        mockService = MockDevicesService()
        sut = DestinationDevicesDefault(service: mockService)
    }

    override func tearDownWithError() throws {
        mockService = nil
        sut = nil
    }

    // MARK: - getDevices

    func test_getDevices_returns_all_devices() async throws {
        // GIVEN
        let expectedDevices = [
            makeDeviceType(name: "iPhone 15", productFamily: .iPhone),
            makeDeviceType(name: "iPad Pro", productFamily: .iPad)
        ]
        mockService.fetchDeviceListReturnValue = makeDeviceList(devicetypes: expectedDevices)

        // WHEN
        let devices = try await sut.getDevices()

        // THEN
        XCTAssertEqual(devices.count, 2)
        XCTAssertEqual(devices[0].name, "iPhone 15")
        XCTAssertEqual(devices[1].name, "iPad Pro")
        XCTAssertEqual(mockService.fetchDeviceListCallsCount, 1)
        XCTAssertTrue(mockService.fetchDeviceListReceivedArguments?.isEmpty ?? false)
    }

    func test_getDevices_returns_empty_array_when_no_devices() async throws {
        // GIVEN
        mockService.fetchDeviceListReturnValue = makeDeviceList(devicetypes: [])

        // WHEN
        let devices = try await sut.getDevices()

        // THEN
        XCTAssertTrue(devices.isEmpty)
    }

    // MARK: - getRuntimes

    func test_getRuntimes_returns_all_runtimes() async throws {
        // GIVEN
        let expectedRuntimes = [
            makeRuntime(name: "iOS 17.0"),
            makeRuntime(name: "iOS 16.0")
        ]
        mockService.fetchDeviceListReturnValue = makeDeviceList(runtimes: expectedRuntimes)

        // WHEN
        let runtimes = try await sut.getRuntimes()

        // THEN
        XCTAssertEqual(runtimes.count, 2)
        XCTAssertEqual(runtimes[0].name, "iOS 17.0")
        XCTAssertEqual(runtimes[1].name, "iOS 16.0")
    }

    func test_getRuntimes_returns_empty_array_when_no_runtimes() async throws {
        // GIVEN
        mockService.fetchDeviceListReturnValue = makeDeviceList(runtimes: [])

        // WHEN
        let runtimes = try await sut.getRuntimes()

        // THEN
        XCTAssertTrue(runtimes.isEmpty)
    }

    // MARK: - getLastDevice

    func test_getLastDevice_returns_last_matching_device() async throws {
        // GIVEN
        let devices = [
            makeDeviceType(name: "iPhone 14", productFamily: .iPhone),
            makeDeviceType(name: "iPad Pro", productFamily: .iPad),
            makeDeviceType(name: "iPhone 15", productFamily: .iPhone)
        ]
        mockService.fetchDeviceListReturnValue = makeDeviceList(devicetypes: devices)

        // WHEN
        let device = try await sut.getLastDevice(productFamily: .iPhone)

        // THEN
        XCTAssertEqual(device.name, "iPhone 15")
        XCTAssertEqual(device.productFamily, .iPhone)
    }

    func test_getLastDevice_throws_when_no_matching_device() async {
        // GIVEN
        let devices = [
            makeDeviceType(name: "iPad Pro", productFamily: .iPad)
        ]
        mockService.fetchDeviceListReturnValue = makeDeviceList(devicetypes: devices)

        // WHEN / THEN
        await assertThrowsAsync { try await sut.getLastDevice(productFamily: .iPhone)
        } errorHandler: { error in
            guard case let DestinationDevicesError.notFoundDevice(productFamily) = error else {
                XCTFail("Expected notFoundDevice error")
                return
            }

            XCTAssertEqual(productFamily, .iPhone)
        }
    }

    // MARK: - getFirstDevice

    func test_getFirstDevice_returns_first_matching_device() async throws {
        // GIVEN
        let devices = [
            makeDeviceType(name: "iPhone 14", productFamily: .iPhone),
            makeDeviceType(name: "iPad Pro", productFamily: .iPad),
            makeDeviceType(name: "iPhone 15", productFamily: .iPhone)
        ]
        mockService.fetchDeviceListReturnValue = makeDeviceList(devicetypes: devices)

        // WHEN
        let device = try await sut.getFirstDevice(productFamily: .iPhone)

        // THEN
        XCTAssertEqual(device.name, "iPhone 14")
        XCTAssertEqual(device.productFamily, .iPhone)
    }

    func test_getFirstDevice_throws_when_no_matching_device() async {
        // GIVEN
        let devices = [
            makeDeviceType(name: "iPad Pro", productFamily: .iPad)
        ]
        mockService.fetchDeviceListReturnValue = makeDeviceList(devicetypes: devices)

        // WHEN / THEN
        await assertThrowsAsync { try await sut.getFirstDevice(productFamily: .iPhone)
        } errorHandler: { error in
            guard case let DestinationDevicesError.notFoundDevice(productFamily) = error else {
                XCTFail("Expected notFoundDevice error")
                return
            }

            XCTAssertEqual(productFamily, .iPhone)
        }
    }

    // MARK: - getFirstRuntime

    func test_getFirstRuntime_returns_first_matching_runtime() async throws {
        // GIVEN
        let runtimes = [
            makeRuntime(name: "tvOS 17.0", supportedDeviceTypes: [
                makeSupportedDeviceType(productFamily: .appleTV)
            ]),
            makeRuntime(name: "iOS 17.0", supportedDeviceTypes: [
                makeSupportedDeviceType(productFamily: .iPhone),
                makeSupportedDeviceType(productFamily: .iPad)
            ])
        ]
        mockService.fetchDeviceListReturnValue = makeDeviceList(runtimes: runtimes)

        // WHEN
        let runtime = try await sut.getFirstRuntime(productFamily: .iPhone)

        // THEN
        XCTAssertEqual(runtime.name, "iOS 17.0")
    }

    func test_getFirstRuntime_throws_when_no_matching_runtime() async {
        // GIVEN
        let runtimes = [
            makeRuntime(name: "tvOS 17.0", supportedDeviceTypes: [
                makeSupportedDeviceType(productFamily: .appleTV)
            ])
        ]
        mockService.fetchDeviceListReturnValue = makeDeviceList(runtimes: runtimes)

        // WHEN / THEN
        await assertThrowsAsync { try await sut.getFirstRuntime(productFamily: .iPhone)
        } errorHandler: { error in
            guard case let DestinationDevicesError.notFoundDevice(productFamily) = error else {
                XCTFail("Expected notFoundDevice error")
                return
            }

            XCTAssertEqual(productFamily, .iPhone)
        }
    }

    // MARK: - getRuntimes(productFamily:)

    func test_getRuntimes_by_productFamily_returns_filtered_runtimes() async throws {
        // GIVEN
        let runtimes = [
            makeRuntime(name: "iOS 17.0", supportedDeviceTypes: [
                makeSupportedDeviceType(productFamily: .iPhone),
                makeSupportedDeviceType(productFamily: .iPad)
            ]),
            makeRuntime(name: "tvOS 17.0", supportedDeviceTypes: [
                makeSupportedDeviceType(productFamily: .appleTV)
            ]),
            makeRuntime(name: "iOS 16.0", supportedDeviceTypes: [
                makeSupportedDeviceType(productFamily: .iPhone)
            ])
        ]
        mockService.fetchDeviceListReturnValue = makeDeviceList(runtimes: runtimes)

        // WHEN
        let filteredRuntimes = try await sut.getRuntimes(productFamily: .iPhone)

        // THEN
        XCTAssertEqual(filteredRuntimes.count, 2)
        XCTAssertEqual(filteredRuntimes[0].name, "iOS 17.0")
        XCTAssertEqual(filteredRuntimes[1].name, "iOS 16.0")
    }

    func test_getRuntimes_by_productFamily_returns_empty_when_no_matching_runtimes() async throws {
        // GIVEN
        let runtimes = [
            makeRuntime(name: "tvOS 17.0", supportedDeviceTypes: [
                makeSupportedDeviceType(productFamily: .appleTV)
            ])
        ]
        mockService.fetchDeviceListReturnValue = makeDeviceList(runtimes: runtimes)

        // WHEN
        let filteredRuntimes = try await sut.getRuntimes(productFamily: .iPhone)

        // THEN
        XCTAssertTrue(filteredRuntimes.isEmpty)
    }

    // MARK: - getDevices(productFamily:)

    func test_getDevices_by_productFamily_returns_filtered_devices() async throws {
        // GIVEN
        let devices = [
            makeDeviceType(name: "iPhone 14", productFamily: .iPhone),
            makeDeviceType(name: "iPad Pro", productFamily: .iPad),
            makeDeviceType(name: "iPhone 15", productFamily: .iPhone),
            makeDeviceType(name: "iPhone 15 Pro", productFamily: .iPhone)
        ]
        mockService.fetchDeviceListReturnValue = makeDeviceList(devicetypes: devices)

        // WHEN
        let filteredDevices = try await sut.getDevices(productFamily: .iPhone)

        // THEN
        XCTAssertEqual(filteredDevices.count, 3)
        XCTAssertTrue(filteredDevices.allSatisfy { $0.productFamily == .iPhone })
    }

    func test_getDevices_by_productFamily_returns_empty_when_no_matching_devices() async throws {
        // GIVEN
        let devices = [
            makeDeviceType(name: "iPad Pro", productFamily: .iPad)
        ]
        mockService.fetchDeviceListReturnValue = makeDeviceList(devicetypes: devices)

        // WHEN
        let filteredDevices = try await sut.getDevices(productFamily: .iPhone)

        // THEN
        XCTAssertTrue(filteredDevices.isEmpty)
    }

    // MARK: - getRunnerVersion

    func test_getRunnerVersion_returns_version_string() async throws {
        // GIVEN
        let expectedVersion = "15.2"
        mockService.getRunnerOsVersionReturnValue = expectedVersion

        // WHEN
        let version = try await sut.getRunnerVersion()

        // THEN
        XCTAssertEqual(version, expectedVersion)
        XCTAssertTrue(mockService.getRunnerOsVersionCalled)
    }

    func test_getRunnerVersion_propagates_service_error() async {
        // GIVEN
        let expectedError = NSError(domain: "test", code: 99)
        mockService.getRunnerOsVersionThrowableError = expectedError

        // WHEN / THEN
        await assertThrowsAsync { try await sut.getRunnerVersion() } errorHandler: { error in
            XCTAssertEqual((error as NSError).code, 99)
        }
    }

    // MARK: - getDevices(name:onlyAvailable:)

    func test_getDevices_by_name_returns_devices() async throws {
        // GIVEN
        let expectedDevices = makeDevices(devices: [
            makeDevice(udid: "UDID-1", name: "iPhone 15"),
            makeDevice(udid: "UDID-2", name: "iPhone 15 Pro")
        ])
        mockService.fetchDevicesReturnValue = expectedDevices

        // WHEN
        let devices = try await sut.getDevices(name: "iPhone", onlyAvailable: true)

        // THEN
        XCTAssertEqual(devices.devices.count, 1)
        XCTAssertEqual(devices.devices.values.first?.count, 2)
        XCTAssertTrue(mockService.fetchDevicesCalled)
        XCTAssertEqual(mockService.fetchDevicesReceivedArguments?.arguments, ["iPhone"])
        XCTAssertTrue(mockService.fetchDevicesReceivedArguments?.available ?? false)
    }

    func test_getDevices_by_name_with_onlyAvailable_false() async throws {
        // GIVEN
        let expectedDevices = makeDevices(devices: [
            makeDevice(udid: "UDID-1", name: "iPhone 15", isAvailable: false)
        ])
        mockService.fetchDevicesReturnValue = expectedDevices

        // WHEN
        let devices = try await sut.getDevices(name: "iPhone", onlyAvailable: false)

        // THEN
        XCTAssertEqual(devices.devices.count, 1)
        XCTAssertFalse(mockService.fetchDevicesReceivedArguments?.available ?? true)
    }

    func test_getDevices_by_name_returns_empty_when_no_devices() async throws {
        // GIVEN
        let expectedDevices = Devices(devices: [:])
        mockService.fetchDevicesReturnValue = expectedDevices

        // WHEN
        let devices = try await sut.getDevices(name: "iPad", onlyAvailable: true)

        // THEN
        XCTAssertTrue(devices.devices.isEmpty)
    }

    func test_getDevices_by_name_propagates_service_error() async {
        // GIVEN
        let expectedError = NSError(domain: "test", code: 77)
        mockService.fetchDevicesThrowableError = expectedError

        // WHEN / THEN
        await assertThrowsAsync { try await sut.getDevices(name: "iPhone", onlyAvailable: true)
        } errorHandler: { error in
            XCTAssertEqual((error as NSError).code, 77)
        }
    }

    // MARK: - Service error propagation

    func test_getDevices_propagates_service_error() async {
        // GIVEN
        let expectedError = NSError(domain: "test", code: 42)
        mockService.fetchDeviceListThrowableError = expectedError

        // WHEN / THEN
        await assertThrowsAsync { try await sut.getDevices() } errorHandler: { error in
            XCTAssertEqual((error as NSError).code, 42)
        }
    }
}

// MARK: - DestinationDevicesLinuxTests

final class DestinationDevicesLinuxTests: XCTestCase {
    private var sut: DestinationDevicesLinux!

    override func setUpWithError() throws {
        sut = DestinationDevicesLinux()
    }

    override func tearDownWithError() throws {
        sut = nil
    }

    func test_getDevices_throws_canNotRunOnLinux() throws {
        XCTAssertThrowsError(try sut.getDevices()) { error in
            guard case DestinationDevicesError.canNotRunOnLinux = error else {
                XCTFail("Expected canNotRunOnLinux error, got \(error)")
                return
            }
        }
    }

    func test_getRuntimes_throws_canNotRunOnLinux() throws {
        XCTAssertThrowsError(try sut.getRuntimes()) { error in
            guard case DestinationDevicesError.canNotRunOnLinux = error else {
                XCTFail("Expected canNotRunOnLinux error, got \(error)")
                return
            }
        }
    }

    func test_getLastDevice_throws_canNotRunOnLinux() throws {
        XCTAssertThrowsError(try sut.getLastDevice(productFamily: .iPhone)) { error in
            guard case DestinationDevicesError.canNotRunOnLinux = error else {
                XCTFail("Expected canNotRunOnLinux error, got \(error)")
                return
            }
        }
    }

    func test_getFirstDevice_throws_canNotRunOnLinux() throws {
        XCTAssertThrowsError(try sut.getFirstDevice(productFamily: .iPhone)) { error in
            guard case DestinationDevicesError.canNotRunOnLinux = error else {
                XCTFail("Expected canNotRunOnLinux error, got \(error)")
                return
            }
        }
    }

    func test_getFirstRuntime_throws_canNotRunOnLinux() throws {
        XCTAssertThrowsError(try sut.getFirstRuntime(productFamily: .iPhone)) { error in
            guard case DestinationDevicesError.canNotRunOnLinux = error else {
                XCTFail("Expected canNotRunOnLinux error, got \(error)")
                return
            }
        }
    }

    func test_getDevices_by_productFamily_throws_canNotRunOnLinux() throws {
        XCTAssertThrowsError(try sut.getDevices(productFamily: .iPhone)) { error in
            guard case DestinationDevicesError.canNotRunOnLinux = error else {
                XCTFail("Expected canNotRunOnLinux error, got \(error)")
                return
            }
        }
    }

    func test_getRuntimes_by_productFamily_throws_canNotRunOnLinux() throws {
        XCTAssertThrowsError(try sut.getRuntimes(productFamily: .iPhone)) { error in
            guard case DestinationDevicesError.canNotRunOnLinux = error else {
                XCTFail("Expected canNotRunOnLinux error, got \(error)")
                return
            }
        }
    }

    func test_getRunnerVersion_throws_canNotRunOnLinux() throws {
        XCTAssertThrowsError(try sut.getRunnerVersion()) { error in
            guard case DestinationDevicesError.canNotRunOnLinux = error else {
                XCTFail("Expected canNotRunOnLinux error, got \(error)")
                return
            }
        }
    }

    func test_getDevices_by_name_throws_canNotRunOnLinux() throws {
        XCTAssertThrowsError(try sut.getDevices(name: "iPhone", onlyAvailable: true)) { error in
            guard case DestinationDevicesError.canNotRunOnLinux = error else {
                XCTFail("Expected canNotRunOnLinux error, got \(error)")
                return
            }
        }
    }
}

// MARK: - Test Helpers

extension DestinationDevicesTests {
    private func makeDeviceType(
        name: String,
        productFamily: ProductFamily,
        identifier: String = "com.apple.CoreSimulator.SimDeviceType.test"
    ) -> DeviceType {
        DeviceType(
            productFamily: productFamily,
            bundlePath: "/path/to/bundle",
            maxRuntimeVersion: 170_000,
            maxRuntimeVersionString: "17.0",
            identifier: identifier,
            modelIdentifier: "test-model",
            minRuntimeVersionString: "14.0",
            minRuntimeVersion: 140_000,
            name: name
        )
    }

    private func makeRuntime(
        name: String,
        supportedDeviceTypes: [SupportedDeviceType] = []
    ) -> Runtime {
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
            supportedDeviceTypes: supportedDeviceTypes
        )
    }

    private func makeSupportedDeviceType(productFamily: ProductFamily) -> SupportedDeviceType {
        SupportedDeviceType(
            bundlePath: "/path/to/bundle",
            name: "Test Device",
            identifier: "com.apple.CoreSimulator.SimDeviceType.test",
            productFamily: productFamily
        )
    }

    private func makeDeviceList(
        devicetypes: [DeviceType] = [],
        runtimes: [Runtime] = []
    ) -> DeviceList {
        DeviceList(devicetypes: devicetypes, runtimes: runtimes)
    }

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
}

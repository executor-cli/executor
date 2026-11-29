import Testing
@testable import DestinationDevices

struct SimulatorNamesTests {
    private func makeDevices() -> DestinationDevicesMock {
        let mock = DestinationDevicesMock()
        mock.getDevicesNameReturnValue = Devices(devices: [
            "com.apple.CoreSimulator.SimRuntime.iOS-27-1": [
                Device(udid: "A", isAvailable: true, deviceTypeIdentifier: "iPhone-17", name: "iPhone 17")
            ]
        ])
        mock.getRuntimesReturnValue = [
            Runtime(
                bundlePath: "", buildversion: "", platform: "iOS", runtimeRoot: "",
                identifier: "com.apple.CoreSimulator.SimRuntime.iOS-27-1", version: "27.1", isInternal: false,
                isAvailable: true, name: "iOS 27.1", supportedDeviceTypes: []
            )
        ]
        return mock
    }

    @Test
    func resolvesDeviceAndRuntimeNames() async throws {
        let mock = makeDevices()
        let names = try await mock.simulatorNames(udid: "A")
        #expect(names?.device == "iPhone 17")
        #expect(names?.runtime == "iOS 27.1")
        #expect(mock.getDevicesNameReceivedArguments?.name == "A")
    }

    @Test
    func unknownUDIDIsNil() async throws {
        #expect(try await makeDevices().simulatorNames(udid: "B") == nil)
    }
}

@testable import DestinationDevices

final class MockDevicesService: DevicesService, @unchecked Sendable {
    // MARK: - fetchDeviceList

    var fetchDeviceListThrowableError: Error?
    var fetchDeviceListCallsCount = 0
    var fetchDeviceListCalled: Bool {
        fetchDeviceListCallsCount > 0
    }

    var fetchDeviceListReceivedArguments: [String]?
    var fetchDeviceListReceivedInvocations: [[String]] = []
    var fetchDeviceListReturnValue: DeviceList!
    var fetchDeviceListClosure: (([String]) throws -> DeviceList)?

    func fetchDeviceList(arguments: [String]) throws -> DeviceList {
        if let error = fetchDeviceListThrowableError {
            throw error
        }
        fetchDeviceListCallsCount += 1
        fetchDeviceListReceivedArguments = arguments
        fetchDeviceListReceivedInvocations.append(arguments)
        return try fetchDeviceListClosure.map { try $0(arguments) } ?? fetchDeviceListReturnValue
    }

    // MARK: - fetchDevices

    var fetchDevicesThrowableError: Error?
    var fetchDevicesCallsCount = 0
    var fetchDevicesCalled: Bool {
        fetchDevicesCallsCount > 0
    }

    var fetchDevicesReceivedArguments: (arguments: [String], available: Bool)?
    var fetchDevicesReceivedInvocations: [(arguments: [String], available: Bool)] = []
    var fetchDevicesReturnValue: Devices!
    var fetchDevicesClosure: (([String], Bool) throws -> Devices)?

    func fetchDevices(arguments: [String], onlyAvailable available: Bool) throws -> Devices {
        if let error = fetchDevicesThrowableError {
            throw error
        }
        fetchDevicesCallsCount += 1
        fetchDevicesReceivedArguments = (arguments, available)
        fetchDevicesReceivedInvocations.append((arguments, available))
        return try fetchDevicesClosure.map { try $0(arguments, available) } ?? fetchDevicesReturnValue
    }

    // MARK: - getRunnerOsVersion

    var getRunnerOsVersionThrowableError: Error?
    var getRunnerOsVersionCallsCount = 0
    var getRunnerOsVersionCalled: Bool {
        getRunnerOsVersionCallsCount > 0
    }

    var getRunnerOsVersionReturnValue: String!
    var getRunnerOsVersionClosure: (() throws -> String)?

    func getRunnerOsVersion() throws -> String {
        if let error = getRunnerOsVersionThrowableError {
            throw error
        }
        getRunnerOsVersionCallsCount += 1
        return try getRunnerOsVersionClosure.map { try $0() } ?? getRunnerOsVersionReturnValue
    }
}

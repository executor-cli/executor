@testable import DestinationDevices

final class DestinationDevicesMock: DestinationDevices, @unchecked Sendable {
    // MARK: - getDevices

    var getDevicesThrowableError: Error?
    var getDevicesCallsCount = 0
    var getDevicesCalled: Bool {
        getDevicesCallsCount > 0
    }

    var getDevicesReturnValue: [DeviceType]!
    var getDevicesClosure: (() throws -> [DeviceType])?

    func getDevices() throws -> [DeviceType] {
        if let error = getDevicesThrowableError {
            throw error
        }
        getDevicesCallsCount += 1
        return try getDevicesClosure.map { try $0() } ?? getDevicesReturnValue
    }

    // MARK: - getRuntimes

    var getRuntimesThrowableError: Error?
    var getRuntimesCallsCount = 0
    var getRuntimesCalled: Bool {
        getRuntimesCallsCount > 0
    }

    var getRuntimesReturnValue: [Runtime]!
    var getRuntimesClosure: (() throws -> [Runtime])?

    func getRuntimes() throws -> [Runtime] {
        if let error = getRuntimesThrowableError {
            throw error
        }
        getRuntimesCallsCount += 1
        return try getRuntimesClosure.map { try $0() } ?? getRuntimesReturnValue
    }

    // MARK: - getLastDevice

    var getLastDeviceThrowableError: Error?
    var getLastDeviceCallsCount = 0
    var getLastDeviceCalled: Bool {
        getLastDeviceCallsCount > 0
    }

    var getLastDeviceReceivedProductFamily: ProductFamily?
    var getLastDeviceReturnValue: DeviceType!
    var getLastDeviceClosure: ((ProductFamily) throws -> DeviceType)?

    func getLastDevice(productFamily: ProductFamily) throws -> DeviceType {
        if let error = getLastDeviceThrowableError {
            throw error
        }
        getLastDeviceCallsCount += 1
        getLastDeviceReceivedProductFamily = productFamily
        return try getLastDeviceClosure.map { try $0(productFamily) } ?? getLastDeviceReturnValue
    }

    // MARK: - getFirstDevice

    var getFirstDeviceThrowableError: Error?
    var getFirstDeviceCallsCount = 0
    var getFirstDeviceCalled: Bool {
        getFirstDeviceCallsCount > 0
    }

    var getFirstDeviceReceivedProductFamily: ProductFamily?
    var getFirstDeviceReturnValue: DeviceType!
    var getFirstDeviceClosure: ((ProductFamily) throws -> DeviceType)?

    func getFirstDevice(productFamily: ProductFamily) throws -> DeviceType {
        if let error = getFirstDeviceThrowableError {
            throw error
        }
        getFirstDeviceCallsCount += 1
        getFirstDeviceReceivedProductFamily = productFamily
        return try getFirstDeviceClosure.map { try $0(productFamily) } ?? getFirstDeviceReturnValue
    }

    // MARK: - getFirstRuntime

    var getFirstRuntimeThrowableError: Error?
    var getFirstRuntimeCallsCount = 0
    var getFirstRuntimeCalled: Bool {
        getFirstRuntimeCallsCount > 0
    }

    var getFirstRuntimeReceivedProductFamily: ProductFamily?
    var getFirstRuntimeReturnValue: Runtime!
    var getFirstRuntimeClosure: ((ProductFamily) throws -> Runtime)?

    func getFirstRuntime(productFamily: ProductFamily) throws -> Runtime {
        if let error = getFirstRuntimeThrowableError {
            throw error
        }
        getFirstRuntimeCallsCount += 1
        getFirstRuntimeReceivedProductFamily = productFamily
        return try getFirstRuntimeClosure.map { try $0(productFamily) } ?? getFirstRuntimeReturnValue
    }

    // MARK: - getRuntimes(productFamily:)

    var getRuntimesProductFamilyThrowableError: Error?
    var getRuntimesProductFamilyCallsCount = 0
    var getRuntimesProductFamilyCalled: Bool {
        getRuntimesProductFamilyCallsCount > 0
    }

    var getRuntimesProductFamilyReceivedProductFamily: ProductFamily?
    var getRuntimesProductFamilyReturnValue: [Runtime]!
    var getRuntimesProductFamilyClosure: ((ProductFamily) throws -> [Runtime])?

    func getRuntimes(productFamily: ProductFamily) throws -> [Runtime] {
        if let error = getRuntimesProductFamilyThrowableError {
            throw error
        }
        getRuntimesProductFamilyCallsCount += 1
        getRuntimesProductFamilyReceivedProductFamily = productFamily
        return try getRuntimesProductFamilyClosure
            .map { try $0(productFamily) } ?? getRuntimesProductFamilyReturnValue
    }

    // MARK: - getDevices(productFamily:)

    var getDevicesProductFamilyThrowableError: Error?
    var getDevicesProductFamilyCallsCount = 0
    var getDevicesProductFamilyCalled: Bool {
        getDevicesProductFamilyCallsCount > 0
    }

    var getDevicesProductFamilyReceivedProductFamily: ProductFamily?
    var getDevicesProductFamilyReturnValue: [DeviceType]!
    var getDevicesProductFamilyClosure: ((ProductFamily) throws -> [DeviceType])?

    func getDevices(productFamily: ProductFamily) throws -> [DeviceType] {
        if let error = getDevicesProductFamilyThrowableError {
            throw error
        }
        getDevicesProductFamilyCallsCount += 1
        getDevicesProductFamilyReceivedProductFamily = productFamily
        return try getDevicesProductFamilyClosure
            .map { try $0(productFamily) } ?? getDevicesProductFamilyReturnValue
    }

    // MARK: - getRunnerVersion

    var getRunnerVersionThrowableError: Error?
    var getRunnerVersionCallsCount = 0
    var getRunnerVersionCalled: Bool {
        getRunnerVersionCallsCount > 0
    }

    var getRunnerVersionReturnValue: String!
    var getRunnerVersionClosure: (() throws -> String)?

    func getRunnerVersion() throws -> String {
        if let error = getRunnerVersionThrowableError {
            throw error
        }
        getRunnerVersionCallsCount += 1
        return try getRunnerVersionClosure.map { try $0() } ?? getRunnerVersionReturnValue
    }

    // MARK: - getDevices(name:onlyAvailable:)

    var getDevicesNameThrowableError: Error?
    var getDevicesNameCallsCount = 0
    var getDevicesNameCalled: Bool {
        getDevicesNameCallsCount > 0
    }

    var getDevicesNameReceivedArguments: (name: String, onlyAvailable: Bool)?
    var getDevicesNameReceivedInvocations: [(name: String, onlyAvailable: Bool)] = []
    var getDevicesNameReturnValue: Devices!
    var getDevicesNameClosure: ((String, Bool) throws -> Devices)?

    func getDevices(name: String, onlyAvailable: Bool) throws -> Devices {
        if let error = getDevicesNameThrowableError {
            throw error
        }
        getDevicesNameCallsCount += 1
        getDevicesNameReceivedArguments = (name, onlyAvailable)
        getDevicesNameReceivedInvocations.append((name, onlyAvailable))
        return try getDevicesNameClosure.map { try $0(name, onlyAvailable) } ?? getDevicesNameReturnValue
    }
}

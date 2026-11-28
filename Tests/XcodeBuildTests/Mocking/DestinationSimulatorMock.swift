import DestinationDevices
import Foundation
@testable import XcodeBuild

final class DestinationSimulatorMock: DestinationSimulator, @unchecked Sendable {
    // MARK: - getSimulator

    var getSimulatorForThrowableError: Error?
    var getSimulatorForCallsCount = 0
    var getSimulatorForCalled: Bool {
        getSimulatorForCallsCount > 0
    }

    var getSimulatorForReceivedType: SimulatorType?
    var getSimulatorForReceivedInvocations: [SimulatorType] = []
    var getSimulatorForReturnValue: String!
    var getSimulatorForClosure: ((SimulatorType) throws -> String)?

    func getSimulator(for type: SimulatorType) throws -> String {
        if let error = getSimulatorForThrowableError {
            throw error
        }
        getSimulatorForCallsCount += 1
        getSimulatorForReceivedType = type
        getSimulatorForReceivedInvocations.append(type)
        return try getSimulatorForClosure.map { try $0(type) } ?? getSimulatorForReturnValue
    }

    // MARK: - getSimulators

    var getSimulatorsForThrowableError: Error?
    var getSimulatorsForCallsCount = 0
    var getSimulatorsForCalled: Bool {
        getSimulatorsForCallsCount > 0
    }

    var getSimulatorsForReceivedType: SimulatorType?
    var getSimulatorsForReceivedInvocations: [SimulatorType] = []
    var getSimulatorsForReturnValue: [String]!
    var getSimulatorsForClosure: ((SimulatorType) throws -> [String])?

    func getSimulators(for type: SimulatorType) throws -> [String] {
        if let error = getSimulatorsForThrowableError {
            throw error
        }
        getSimulatorsForCallsCount += 1
        getSimulatorsForReceivedType = type
        getSimulatorsForReceivedInvocations.append(type)
        return try getSimulatorsForClosure.map { try $0(type) } ?? getSimulatorsForReturnValue
    }

    // MARK: - getSimulator(for:deviceName:runtimeName:)

    var getSimulatorForDeviceNameThrowableError: Error?
    var getSimulatorForDeviceNameCallsCount = 0
    var getSimulatorForDeviceNameCalled: Bool {
        getSimulatorForDeviceNameCallsCount > 0
    }

    var getSimulatorForDeviceNameReceivedArguments: (
        type: SimulatorType,
        deviceName: DeviceName?,
        runtimeName: String?
    )?
    var getSimulatorForDeviceNameReceivedInvocations: [(
        type: SimulatorType,
        deviceName: DeviceName?,
        runtimeName: String?
    )] = []
    var getSimulatorForDeviceNameReturnValue: String!
    var getSimulatorForDeviceNameClosure: ((SimulatorType, DeviceName?, String?) throws -> String)?

    func getSimulator(
        for type: SimulatorType,
        deviceName: DeviceName?,
        runtimeName: String?
    ) throws -> String {
        if let error = getSimulatorForDeviceNameThrowableError {
            throw error
        }
        getSimulatorForDeviceNameCallsCount += 1
        getSimulatorForDeviceNameReceivedArguments = (type, deviceName, runtimeName)
        getSimulatorForDeviceNameReceivedInvocations.append((type, deviceName, runtimeName))
        return try getSimulatorForDeviceNameClosure
            .map { try $0(type, deviceName, runtimeName) } ?? getSimulatorForDeviceNameReturnValue
    }
}

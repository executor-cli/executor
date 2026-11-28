import DestinationDevices
import Foundation
@testable import XcodeBuild

// MARK: - PlatformDestinationUseCaseMock -

final class PlatformDestinationUseCaseMock: PlatformDestinationUseCase {
    // MARK: - destination

    var destinationForPlatformIsGenericThrowableError: Error?
    var destinationForPlatformIsGenericCallsCount = 0
    var destinationForPlatformIsGenericCalled: Bool {
        destinationForPlatformIsGenericCallsCount > 0
    }

    var destinationForPlatformIsGenericReceivedArguments: (platform: Platform, isGeneric: Bool)?
    var destinationForPlatformIsGenericReceivedInvocations: [(platform: Platform, isGeneric: Bool)] = []
    var destinationForPlatformIsGenericReturnValue: String!
    var destinationForPlatformIsGenericClosure: ((Platform, Bool) throws -> String)?

    func destination(forPlatform platform: Platform, isGeneric: Bool) throws -> String {
        if let error = destinationForPlatformIsGenericThrowableError {
            throw error
        }
        destinationForPlatformIsGenericCallsCount += 1
        destinationForPlatformIsGenericReceivedArguments = (platform: platform, isGeneric: isGeneric)
        destinationForPlatformIsGenericReceivedInvocations.append((platform: platform, isGeneric: isGeneric))
        return try destinationForPlatformIsGenericClosure
            .map { try $0(platform, isGeneric) } ?? destinationForPlatformIsGenericReturnValue
    }

    // MARK: - destination

    var destinationForPlatformDeviceNameRuntimeNameThrowableError: Error?
    var destinationForPlatformDeviceNameRuntimeNameCallsCount = 0
    var destinationForPlatformDeviceNameRuntimeNameCalled: Bool {
        destinationForPlatformDeviceNameRuntimeNameCallsCount > 0
    }

    var destinationForPlatformDeviceNameRuntimeNameReceivedArguments: (
        platform: Platform,
        deviceName: DeviceName?,
        runtimeName: String?
    )?
    var destinationForPlatformDeviceNameRuntimeNameReceivedInvocations: [(
        platform: Platform,
        deviceName: DeviceName?,
        runtimeName: String?
    )] = []
    var destinationForPlatformDeviceNameRuntimeNameReturnValue: String!
    var destinationForPlatformDeviceNameRuntimeNameClosure: ((Platform, DeviceName?, String?) throws
        -> String
    )?

    func destination(
        forPlatform platform: Platform,
        deviceName: DeviceName?,
        runtimeName: String?
    ) throws -> String {
        if let error = destinationForPlatformDeviceNameRuntimeNameThrowableError {
            throw error
        }
        destinationForPlatformDeviceNameRuntimeNameCallsCount += 1
        destinationForPlatformDeviceNameRuntimeNameReceivedArguments = (
            platform: platform,
            deviceName: deviceName,
            runtimeName: runtimeName
        )
        destinationForPlatformDeviceNameRuntimeNameReceivedInvocations.append((
            platform: platform,
            deviceName: deviceName,
            runtimeName: runtimeName
        ))
        return try destinationForPlatformDeviceNameRuntimeNameClosure.map { try $0(
            platform,
            deviceName,
            runtimeName
        ) } ?? destinationForPlatformDeviceNameRuntimeNameReturnValue
    }
}

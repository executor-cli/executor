import Foundation
import Path
@testable import SecurityKit

final class ProvisioningProfileServiceMock: ProvisioningProfileService, @unchecked Sendable {
    func decodeProfile(at path: AbsolutePath) throws -> ProvisioningProfile {
        guard let profile = listReturnValue.first(where: { $0.path == path }) else {
            throw ProvisioningProfileError.invalidPlist(path)
        }

        return profile
    }

    // MARK: - list

    var listCallsCount = 0
    var listCalled: Bool {
        listCallsCount > 0
    }

    var listReturnValue: [ProvisioningProfile] = []
    var listClosure: (() throws -> [ProvisioningProfile])?
    var listThrowableError: Error?

    func list() throws -> [ProvisioningProfile] {
        if let error = listThrowableError {
            throw error
        }
        listCallsCount += 1
        if let closure = listClosure {
            return try closure()
        }
        return listReturnValue
    }

    // MARK: - deleteProfiles

    var deleteProfilesCallsCount = 0
    var deleteProfilesCalled: Bool {
        deleteProfilesCallsCount > 0
    }

    var deleteProfilesClosure: (() throws -> Void)?
    var deleteProfilesThrowableError: Error?

    func deleteProfiles() throws {
        if let error = deleteProfilesThrowableError {
            throw error
        }
        deleteProfilesCallsCount += 1
        try deleteProfilesClosure?()
    }
}

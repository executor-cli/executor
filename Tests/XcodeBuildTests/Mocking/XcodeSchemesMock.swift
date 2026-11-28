import DestinationDevices
import Foundation
@testable import XcodeBuild

// MARK: - XcodeSchemesMock -

final class XcodeSchemesMock: XcodeSchemes {
    var allVerboseThrowableError: Error?
    var allVerboseCallsCount = 0
    var allVerboseCalled: Bool {
        allVerboseCallsCount > 0
    }

    var allVerboseReceivedArguments: (projectPath: ProjectPath?, verbose: Bool)?
    var allVerboseReceivedInvocations: [(projectPath: ProjectPath?, verbose: Bool)] = []
    var allVerboseReturnValue: Workspace!
    var allVerboseClosure: ((ProjectPath?, Bool) throws -> Workspace)?

    func all(_ projectPath: ProjectPath?, verbose: Bool) throws -> Workspace {
        if let error = allVerboseThrowableError {
            throw error
        }
        allVerboseCallsCount += 1
        allVerboseReceivedArguments = (projectPath: projectPath, verbose: verbose)
        allVerboseReceivedInvocations.append((projectPath: projectPath, verbose: verbose))
        return try allVerboseClosure.map { try $0(projectPath, verbose) } ?? allVerboseReturnValue
    }
}

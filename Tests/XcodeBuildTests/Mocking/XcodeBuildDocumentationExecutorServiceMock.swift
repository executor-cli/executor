@testable import XcodeBuild

final class XcodeBuildDocumentationExecutorServiceMock: XcodeBuildDocumentationExecutorService,
    @unchecked Sendable {
    // MARK: - generateDoccArchives

    var generateDoccArchivesThrowableError: Error?
    var generateDoccArchivesCallsCount = 0
    var generateDoccArchivesReceivedArguments: (arguments: [String], environments: [String: String])?
    var generateDoccArchivesReceivedInvocations: [(arguments: [String], environments: [String: String])] = []

    func generateDoccArchives(arguments: [String], environments: [String: String]) throws {
        if let error = generateDoccArchivesThrowableError {
            throw error
        }
        generateDoccArchivesCallsCount += 1
        generateDoccArchivesReceivedArguments = (arguments, environments)
        generateDoccArchivesReceivedInvocations.append((arguments, environments))
    }

    // MARK: - docc

    var doccThrowableError: Error?
    var doccCallsCount = 0
    var doccReceivedInvocations: [[String]] = []

    func docc(arguments: [String]) throws {
        if let error = doccThrowableError {
            throw error
        }
        doccCallsCount += 1
        doccReceivedInvocations.append(arguments)
    }

    // MARK: - doccPath

    var doccPathThrowableError: Error?
    var doccPathCallsCount = 0
    var doccPathReturnValue: String = "/path/to/docc"

    func doccPath() throws -> String {
        if let error = doccPathThrowableError {
            throw error
        }
        doccPathCallsCount += 1
        return doccPathReturnValue
    }
}

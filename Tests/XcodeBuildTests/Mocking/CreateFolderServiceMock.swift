import ExecutorCore
import Foundation
@testable import XcodeBuild

final class CreateFolderServiceMock: CreateFolderService {
    // MARK: - createDirectory

    var createDirectoryAtPathWithIntermediateDirectoriesAttributesThrowableError: Error?
    var createDirectoryAtPathWithIntermediateDirectoriesAttributesCallsCount = 0
    var createDirectoryAtPathWithIntermediateDirectoriesAttributesCalled: Bool {
        createDirectoryAtPathWithIntermediateDirectoriesAttributesCallsCount > 0
    }

    var createDirectoryAtPathWithIntermediateDirectoriesAttributesReceivedArguments: (
        path: String,
        createIntermediates: Bool,
        attributes: [FileAttributeKey: Any]?
    )?
    var createDirectoryAtPathWithIntermediateDirectoriesAttributesReceivedInvocations: [(
        path: String,
        createIntermediates: Bool,
        attributes: [FileAttributeKey: Any]?
    )] = []
    var createDirectoryAtPathWithIntermediateDirectoriesAttributesClosure: ((
        String,
        Bool,
        [FileAttributeKey: Any]?
    ) throws -> Void)?

    func createDirectory(
        atPath path: String,
        withIntermediateDirectories createIntermediates: Bool,
        attributes: [FileAttributeKey: Any]?
    ) throws {
        if let error = createDirectoryAtPathWithIntermediateDirectoriesAttributesThrowableError {
            throw error
        }
        createDirectoryAtPathWithIntermediateDirectoriesAttributesCallsCount += 1
        createDirectoryAtPathWithIntermediateDirectoriesAttributesReceivedArguments = (
            path: path,
            createIntermediates: createIntermediates,
            attributes: attributes
        )
        createDirectoryAtPathWithIntermediateDirectoriesAttributesReceivedInvocations.append((
            path: path,
            createIntermediates: createIntermediates,
            attributes: attributes
        ))
        try createDirectoryAtPathWithIntermediateDirectoriesAttributesClosure?(
            path,
            createIntermediates,
            attributes
        )
    }
}

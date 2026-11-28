import ExecutorCore
import Foundation

final class FileManagerMock: FileManagerProtocol, @unchecked Sendable {
    // MARK: - currentDirectoryPath

    var currentDirectoryPathCallsCount = 0
    var currentDirectoryPathCalled: Bool {
        currentDirectoryPathCallsCount > 0
    }

    var underlyingCurrentDirectoryPath: String!
    var currentDirectoryPath: String {
        underlyingCurrentDirectoryPath
    }

    // MARK: - isDirectory

    var isDirectoryAtCallsCount = 0
    var isDirectoryAtReceivedInvocations: [URL] = []
    var isDirectoryAtReturnValue: Bool = false
    var isDirectoryAtClosure: ((URL) -> Bool)?

    func isDirectory(at url: URL) -> Bool {
        isDirectoryAtCallsCount += 1
        isDirectoryAtReceivedInvocations.append(url)
        return isDirectoryAtClosure.map { $0(url) } ?? isDirectoryAtReturnValue
    }

    // MARK: - createDirectory (URL)

    var createDirectoryAtURLThrowableError: Error?
    var createDirectoryAtURLCallsCount = 0
    var createDirectoryAtURLReceivedInvocations: [(
        path: URL,
        createIntermediates: Bool,
        attributes: [FileAttributeKey: Any]?
    )] = []

    func createDirectory(
        at path: URL,
        withIntermediateDirectories createIntermediates: Bool,
        attributes: [FileAttributeKey: Any]?
    ) throws {
        if let error = createDirectoryAtURLThrowableError {
            throw error
        }
        createDirectoryAtURLCallsCount += 1
        createDirectoryAtURLReceivedInvocations.append((
            path: path,
            createIntermediates: createIntermediates,
            attributes: attributes
        ))
    }

    // MARK: - createDirectory (String path)

    var createDirectoryAtPathThrowableError: Error?
    var createDirectoryAtPathCallsCount = 0
    var createDirectoryAtPathReceivedInvocations: [(
        path: String,
        createIntermediates: Bool,
        attributes: [FileAttributeKey: Any]?
    )] = []

    func createDirectory(
        atPath path: String,
        withIntermediateDirectories createIntermediates: Bool,
        attributes: [FileAttributeKey: Any]?
    ) throws {
        if let error = createDirectoryAtPathThrowableError {
            throw error
        }
        createDirectoryAtPathCallsCount += 1
        createDirectoryAtPathReceivedInvocations.append((
            path: path,
            createIntermediates: createIntermediates,
            attributes: attributes
        ))
    }

    // MARK: - fileExists

    var fileExistsAtPathCallsCount = 0
    var fileExistsAtPathReceivedInvocations: [String] = []
    var fileExistsAtPathReturnValue: Bool = false
    var fileExistsAtPathClosure: ((String) -> Bool)?

    func fileExists(atPath path: String) -> Bool {
        fileExistsAtPathCallsCount += 1
        fileExistsAtPathReceivedInvocations.append(path)
        return fileExistsAtPathClosure.map { $0(path) } ?? fileExistsAtPathReturnValue
    }

    // MARK: - removeItem (URL)

    var removeItemAtURLThrowableError: Error?
    var removeItemAtURLCallsCount = 0
    var removeItemAtURLReceivedInvocations: [URL] = []

    func removeItem(at url: URL) throws {
        if let error = removeItemAtURLThrowableError {
            throw error
        }
        removeItemAtURLCallsCount += 1
        removeItemAtURLReceivedInvocations.append(url)
    }

    // MARK: - removeItem (String path)

    var removeItemAtPathThrowableError: Error?
    var removeItemAtPathCallsCount = 0
    var removeItemAtPathReceivedInvocations: [String] = []

    func removeItem(atPath path: String) throws {
        if let error = removeItemAtPathThrowableError {
            throw error
        }
        removeItemAtPathCallsCount += 1
        removeItemAtPathReceivedInvocations.append(path)
    }

    // MARK: - copyItem

    var copyItemAtPathToPathThrowableError: Error?
    var copyItemAtPathToPathCallsCount = 0
    var copyItemAtPathToPathReceivedInvocations: [(atPath: String, toPath: String)] = []

    func copyItem(atPath srcPath: String, toPath dstPath: String) throws {
        if let error = copyItemAtPathToPathThrowableError {
            throw error
        }
        copyItemAtPathToPathCallsCount += 1
        copyItemAtPathToPathReceivedInvocations.append((atPath: srcPath, toPath: dstPath))
    }

    // MARK: - createFile (stub)

    @discardableResult
    func createFile(
        atPath path: String,
        contents data: Data?,
        attributes attr: [FileAttributeKey: Any]?
    ) -> Bool {
        true
    }

    // MARK: - contents (stub)

    func contents(atPath path: String) -> Data? {
        nil
    }

    // MARK: - contentsOfDirectory (stub)

    func contentsOfDirectory(
        at url: URL,
        includingPropertiesForKeys keys: [URLResourceKey]?,
        options mask: FileManager.DirectoryEnumerationOptions
    ) throws -> [URL] {
        []
    }

    // MARK: - moveItem (stub)

    func moveItem(atPath srcPath: String, toPath dstPath: String) throws {}

    // MARK: - pathForCLI (stub)

    func pathForCLI(withName name: String) -> String? {
        nil
    }
}

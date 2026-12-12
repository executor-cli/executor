import ExecutorCore
import Foundation

final class FileManagerInMemoryStub: FileManagerProtocol, @unchecked Sendable {
    var failCreation = false
    var files: [String: Data] = [:]
    var createdFiles: [(path: String, contents: Data?)] = []

    var currentDirectoryPath: String {
        "/"
    }

    func fileExists(atPath path: String) -> Bool {
        files[path] != nil
    }

    @discardableResult
    func createFile(
        atPath path: String,
        contents data: Data?,
        attributes attr: [FileAttributeKey: Any]?
    ) -> Bool {
        if failCreation {
            return false
        }
        createdFiles.append((path: path, contents: data))
        files[path] = data ?? Data()
        return true
    }

    func contents(atPath path: String) -> Data? {
        files[path]
    }

    func removeItem(atPath path: String) throws {
        files.removeValue(forKey: path)
    }

    func removeItem(at URL: URL) throws {
        files.removeValue(forKey: URL.path)
    }

    func isDirectory(at url: URL) -> Bool {
        false
    }

    func contentsOfDirectory(
        at url: URL,
        includingPropertiesForKeys keys: [URLResourceKey]?,
        options mask: FileManager.DirectoryEnumerationOptions
    ) throws -> [URL] {
        []
    }

    func createDirectory(
        atPath path: String,
        withIntermediateDirectories createIntermediates: Bool,
        attributes: [FileAttributeKey: Any]?
    ) throws {}

    func createDirectory(
        at path: URL,
        withIntermediateDirectories createIntermediates: Bool,
        attributes: [FileAttributeKey: Any]?
    ) throws {}

    func moveItem(atPath srcPath: String, toPath dstPath: String) throws {
        if let data = files.removeValue(forKey: srcPath) {
            files[dstPath] = data
        }
    }

    func copyItem(atPath srcPath: String, toPath dstPath: String) throws {
        if let data = files[srcPath] {
            files[dstPath] = data
        }
    }

    func pathForCLI(withName name: String) -> String? {
        nil
    }
}

import ExecutorCore
import Foundation

final class CLILookupStub: FileManagerProtocol, @unchecked Sendable {
    private(set) var pathForCLINames: [String] = []
    var pathForCLIReturnValue: String?

    func pathForCLI(withName name: String) -> String? {
        pathForCLINames.append(name)
        return pathForCLIReturnValue
    }

    var currentDirectoryPath: String {
        ""
    }

    func fileExists(atPath _: String) -> Bool {
        false
    }

    @discardableResult
    func createFile(
        atPath _: String,
        contents _: Data?,
        attributes _: [FileAttributeKey: Any]?
    ) -> Bool {
        false
    }

    func removeItem(atPath _: String) throws {}
    func removeItem(at _: URL) throws {}
    func contents(atPath _: String) -> Data? {
        nil
    }

    func isDirectory(at _: URL) -> Bool {
        false
    }

    func contentsOfDirectory(
        at _: URL,
        includingPropertiesForKeys _: [URLResourceKey]?,
        options _: FileManager.DirectoryEnumerationOptions
    ) throws -> [URL] {
        []
    }

    func createDirectory(
        atPath _: String,
        withIntermediateDirectories _: Bool,
        attributes _: [FileAttributeKey: Any]?
    ) throws {}

    func createDirectory(
        at _: URL,
        withIntermediateDirectories _: Bool,
        attributes _: [FileAttributeKey: Any]?
    ) throws {}

    func moveItem(atPath _: String, toPath _: String) throws {}
    func copyItem(atPath _: String, toPath _: String) throws {}
}

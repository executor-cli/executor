import Foundation

public protocol FileManagerProtocol: Sendable {
    var currentDirectoryPath: String { get }
    func fileExists(atPath path: String) -> Bool
    @discardableResult
    func createFile(atPath path: String, contents data: Data?, attributes attr: [FileAttributeKey: Any]?)
        -> Bool
    func removeItem(atPath path: String) throws
    func removeItem(at URL: URL) throws
    func contents(atPath path: String) -> Data?
    func isDirectory(at url: URL) -> Bool
    func contentsOfDirectory(
        at url: URL,
        includingPropertiesForKeys keys: [URLResourceKey]?,
        options mask: FileManager.DirectoryEnumerationOptions
    ) throws -> [URL]
    func createDirectory(
        atPath path: String,
        withIntermediateDirectories createIntermediates: Bool,
        attributes: [FileAttributeKey: Any]?
    ) throws
    func createDirectory(
        at path: URL,
        withIntermediateDirectories createIntermediates: Bool,
        attributes: [FileAttributeKey: Any]?
    ) throws

    func moveItem(atPath srcPath: String, toPath dstPath: String) throws
    func copyItem(atPath srcPath: String, toPath dstPath: String) throws
    func pathForCLI(withName name: String) -> String?
}

extension FileManagerProtocol {
    /// Resolves a CLI tool by name or throws when no candidate path exists.
    /// - Parameter name: Executable name to look up via ``pathForCLI(withName:)``.
    /// - Returns: Absolute path to the located CLI tool.
    /// - Throws: ``FileManagerError/pathForCLINotFound(_:)`` when no candidate path matches.
    public func searchPathForCLI(withName name: String) throws -> String {
        guard let path = pathForCLI(withName: name) else {
            throw FileManagerError.pathForCLINotFound(name)
        }

        return path
    }
}

public enum FileManagerError: Error {
    case pathForCLINotFound(String)
}

extension FileManager: @retroactive @unchecked Sendable {}
extension FileManager: FileManagerProtocol {}

extension FileManager {
    /// Check if file url is directory or not
    /// - Parameter url: The file url.
    /// - Returns: True if folder otherwise is file
    public func isDirectory(at url: URL) -> Bool {
        existence(at: url) == .directory
    }
}

enum FileExistence: Equatable {
    case none
    case file
    case directory
}

extension FileManager {
    func existence(at url: URL) -> FileExistence {
        var isDirectory: ObjCBool = false
        let exists = fileExists(atPath: url.path, isDirectory: &isDirectory)

        switch (exists, isDirectory.boolValue) {
        case (false, _): return .none
        case (true, false): return .file
        case (true, true): return .directory
        }
    }
}

extension FileManager {
    /// Searches for a CLI tool in common macOS installation paths
    /// - Parameter name: The name of the CLI tool to search for
    /// - Returns: The full path to the CLI tool if found, otherwise nil
    public func pathForCLI(withName name: String) -> String? {
        // Homebrew installs to different directories on apple silicon and intel macs...
        let homeDirectoryForCurrentUser = homeDirectoryForCurrentUser.path()
        let paths = [
            "/bin/\(name)",
            "/usr/bin/\(name)",
            "/usr/sbin/\(name)",
            "/usr/local/bin/\(name)",
            "/opt/homebrew/bin/\(name)",
            "/usr/local/opt/\(name)",
            "\(homeDirectoryForCurrentUser).local/share/swiftly/bin/\(name)",
            "\(homeDirectoryForCurrentUser).local/bin/\(name)",
            "\(homeDirectoryForCurrentUser).local/sbin/\(name)"
        ]

        for path in paths {
            if fileExists(atPath: path) {
                return path
            }
        }

        return nil
    }
}

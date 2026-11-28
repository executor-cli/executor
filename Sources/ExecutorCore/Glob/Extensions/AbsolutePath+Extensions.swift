import Foundation
@_exported import Path

extension AbsolutePath {
    package func glob(pattern: String) -> [AbsolutePath] {
        Glob(pattern: appending(try! RelativePath(validating: pattern)).pathString)
            .paths
            .compactMap { try? AbsolutePath(validating: $0) }
    }

    /// The current working directory of the file system.
    ///
    /// Retrieves the absolute path of the current working directory.
    /// - Throws: A runtime error if the current directory path cannot be validated.
    public static var currentWorkingDirectory: AbsolutePath {
        try! AbsolutePath(validating: FileManager.default.currentDirectoryPath)
    }

    /// The temporary working directory.
    public static var temporary: AbsolutePath {
        try! AbsolutePath(validating: NSTemporaryDirectory())
    }

    /// The home directory for current user.
    public static var homeDirectoryForCurrentUser: AbsolutePath {
        try! AbsolutePath(validating: FileManager.default.homeDirectoryForCurrentUser.path)
    }

    /// The home directory for current user.
    public static var libraryForCurrentUser: AbsolutePath {
        homeDirectoryForCurrentUser.appending(component: "Library")
    }

    /// A Boolean value indicating whether the path represents the current working directory.
    public var isCurrentWorkingDirectory: Bool {
        self == .currentWorkingDirectory
    }

    /// A Boolean value indicating whether the path is an empty string.
    public var isEmpty: Bool {
        pathString.isEmpty
    }
}

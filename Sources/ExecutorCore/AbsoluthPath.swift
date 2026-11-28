import Foundation
@_exported import Path

extension AbsolutePath {
    /// Init `AbsoluthePath` to transform argument from string into `AbsoluthePath`
    ///
    /// This init is used to extend `ExpressibleByArgument`
    ///
    /// - Parameter argument: The argument come form command
    public init?(argument: String) {
        let url: AbsolutePath? = if argument.isEmpty {
            .currentWorkingDirectory
        } else if argument == "." {
            .currentWorkingDirectory
        } else if argument.hasPrefix("./") {
            .currentWorkingDirectory.appending(component: argument.deletingPrefix("./"))
        } else if !argument.hasPrefix("/") {
            .currentWorkingDirectory.appending(component: argument)
        } else {
            try? AbsolutePath(validating: argument)
        }
        guard let url else { return nil }

        self = url
    }
}

extension String {
    package func deletingPrefix(_ prefix: String) -> String {
        guard hasPrefix(prefix) else { return self }

        return String(dropFirst(prefix.count))
    }
}

extension AbsolutePath {
    /// The path url
    public var path: URL {
        URL(fileURLWithPath: pathString)
    }
}

extension AbsolutePath {
    /// Default export archive staging directory under the system's temp folder.
    public static let exportArchivePath = AbsolutePath.temporary.appending(component: "exportArchive")
}

extension FileManagerProtocol {
    /// The current working directory as an `AbsolutePath`.
    public var currentWorkingDirectory: AbsolutePath {
        AbsolutePath.currentWorkingDirectory
    }
}

import Path

public enum ProjectPath: CustomStringConvertible {
    case workspace(AbsolutePath)
    case project(AbsolutePath)

    var directory: AbsolutePath {
        switch self {
        case let .project(path):
            path.parentDirectory
        case let .workspace(path):
            path.parentDirectory
        }
    }

    public var description: String {
        switch self {
        case let .project(path):
            "project \(path.pathString)"
        case let .workspace(path):
            "workspace \(path.pathString)"
        }
    }

    var arguments: [String] {
        switch self {
        case let .project(path):
            ["-project", path.pathString]
        case let .workspace(path):
            ["-workspace", path.pathString]
        }
    }
}

import ExecutorCore

enum XcodeBuildOutputError: FatalError, Equatable {
    case failed(exitCode: Int32, errors: Int, logPath: AbsolutePath)

    var description: String {
        switch self {
        case let .failed(exitCode, errors, _):
            "xcodebuild exited with \(exitCode): \(errors) error(s), see the summary above"
        }
    }

    var context: String {
        "We were running xcodebuild"
    }

    var nextSteps: [String] {
        switch self {
        case let .failed(_, _, logPath):
            ["Read the full log at \(logPath.pathString)"]
        }
    }
}

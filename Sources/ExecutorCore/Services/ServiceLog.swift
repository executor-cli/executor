/// A per-run diagnostic sink for service boundaries. Static messages prevent
/// accidentally interpolating command arguments, output or errors into logs.
public struct ServiceLog: Sendable {
    /// Distinguishes progress from failures without coupling services to a logging backend.
    public enum Level: Sendable {
        case debug
        case error
    }

    private let write: @Sendable (Level, StaticString) -> Void

    /// Adapts the caller's logger. Library calls are silent by default.
    public init(write: @escaping @Sendable (Level, StaticString) -> Void = { _, _ in }) {
        self.write = write
    }

    /// Records a step or its outcome.
    public func debug(_ message: StaticString) {
        write(.debug, message)
    }

    /// Records a failed operation without rendering the associated error.
    public func error(_ message: StaticString) {
        write(.error, message)
    }
}

import Foundation

/// Basic logging capability with `log`, `info`, and `error` severity levels.
public protocol Loggable {
    /// Logs a generic message.
    func log(
        _ items: Any...,
        file: String,
        line: UInt,
        column: UInt,
        function: String
    )

    /// Logs an informational message.
    func info(
        _ items: Any...,
        file: String,
        line: UInt,
        column: UInt,
        function: String
    )

    /// Logs an error message.
    func error(
        _ items: Any...,
        file: String,
        line: UInt,
        column: UInt,
        function: String
    )
}

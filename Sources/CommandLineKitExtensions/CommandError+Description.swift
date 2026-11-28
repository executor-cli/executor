import CommandLineKit
import Foundation

/// Callers log failures with `"\(error)"`, which ignores `LocalizedError` and would print the raw
/// `CommandResult` (byte counts) instead of the stderr that `errorDescription` carries.
extension CommandError: @retroactive CustomStringConvertible {
    public var description: String {
        errorDescription ?? localizedDescription
    }
}

extension CommandError {
    /// The trimmed stderr of a command that ran and failed, `nil` when the command never produced a result.
    public var failureOutput: String? {
        switch self {
        case let .nonZeroExit(result), let .uncaughtSignal(_, result):
            String(decoding: result.stderr, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
        case .executableNotFound, .launchFailed, .outputHandling:
            nil
        }
    }
}

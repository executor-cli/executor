import Foundation
import LoggerKit
import LoggerKitStderr
import LoggingKitWrapper

/// Keep diagnostics off stdout and retain stderr logging in read-only working directories.
enum SwiftCommandLog {
    static func make(for command: String, verbose: Bool) -> (any LoggerWrapper)? {
        var destinations: [any LoggerDestination] = [
            LoggerFactory.stderrLoggerDestination(minimumLevel: verbose ? .debug : .error)
        ]
        if let destination = try? CommandFileLog() {
            destinations.append(destination)
        }
        return try? LoggerWrapperFactory.makeLoggerKit(for: command, destinations: destinations)
    }
}

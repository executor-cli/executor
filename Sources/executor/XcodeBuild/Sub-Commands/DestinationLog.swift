import ExecutorCore
import Foundation
import LoggerKit
import LoggerKitStderr
import LoggingKitWrapper

/// Leave stdout to the destination table, even in verbose mode.
enum DestinationLog {
    static func make(verbose: Bool = false) -> ServiceLog {
        var destinations: [any LoggerDestination] = [
            LoggerFactory.stderrLoggerDestination(minimumLevel: verbose ? .debug : .warning)
        ]
        let file = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
            .appendingPathComponent("app.log")
        if let log = try? LoggerFactory.fileLoggerDestination(fileURL: file, fileOverride: false) {
            destinations.append(log)
        }
        let logger = try? LoggerWrapperFactory.makeLoggerKit(for: "destination", destinations: destinations)
        return ServiceLog { level, message in
            switch level {
            case .debug: logger?.debug(for: Self.self, message: "\(message)")
            case .error: logger?.error(for: Self.self, message: "\(message)")
            }
        }
    }
}

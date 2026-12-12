import ArgumentParser
import Foundation
import LoggerKit
import LoggerKitStderr
import LoggingKitWrapper

/// One command invocation. Fixed messages keep paths, test contents and tool errors out of the logs.
final class ReportLog {
    private let component: String
    private let logger: (any LoggerWrapper)?
    private var step: StaticString = "Starting"

    init(component: String, verbose: Bool) {
        self.component = component
        var destinations: [any LoggerDestination] = [
            LoggerFactory.stderrLoggerDestination(minimumLevel: verbose ? .debug : .error)
        ]
        let file = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
            .appendingPathComponent("app.log")
        if let destination = try? LoggerFactory.fileLoggerDestination(fileURL: file, fileOverride: false) {
            destinations.append(destination)
        }
        self.logger = try? LoggerWrapperFactory.makeLoggerKit(for: component, destinations: destinations)
    }

    func progress(_ step: StaticString) {
        self.step = step
        logger?.debug(for: Self.self, message: "[\(component)] \(step)")
    }

    /// Avoid passing the underlying error (which can include stderr) to ArgumentParser.
    func failure() -> ExitCode {
        let message = "[\(component)] \(step) failed"
        if let logger {
            logger.error(for: Self.self, message: "\(message)")
        } else {
            FileHandle.standardError.write(Data("\(message)\n".utf8))
        }
        return .failure
    }
}

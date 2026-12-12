import ArgumentParser
import DeployKit
import Foundation
import LoggerKit
import LoggerKitStderr
import LoggingKitWrapper

/// Covers argument-dependent setup and standalone commands that don't create a DeployService.
protocol LoggedDeployCommand: AsyncParsableCommand {
    var verbose: Bool { get }
    func run(logger: (any LoggerWrapper)?) async throws
}

extension LoggedDeployCommand {
    func run() async throws {
        let name = Self.configuration.commandName ?? String(describing: Self.self)
        let logger = makeLogger()
        logger?.debug(for: Self.self, message: "[deploy] Starting \(name)")
        do {
            try await run(logger: logger)
            logger?.debug(for: Self.self, message: "[deploy] Finished \(name)")
        } catch let exit as ExitCode {
            throw exit
        } catch {
            let detail = DeploymentDiagnostic.message(error, secrets: sensitiveArguments)
            if let logger {
                logger.error(for: Self.self, message: "[deploy] \(name) failed — \(detail)")
            } else {
                FileHandle.standardError.write(Data("[deploy] \(name) failed — \(detail)\n".utf8))
            }
            throw ExitCode.failure
        }
    }

    /// DeployKit already reports service failures with the failing operation and resolved secrets redacted.
    func executeDeployment(
        _ service: any DeployService, options: DeployServiceParameters, logger: (any LoggerWrapper)?
    ) async throws {
        do {
            try await service.deploy(options: options)
        } catch where logger != nil {
            throw ExitCode.failure
        }
    }

    private func makeLogger() -> (any LoggerWrapper)? {
        var destinations: [any LoggerDestination] = [
            LoggerFactory.consoleLoggerDestination(
                minimumLevel: verbose ? .debug : .info,
                rules: [LoggerFactory.levelLogRule(.debug ... .notice)]
            ),
            LoggerFactory.stderrLoggerDestination(minimumLevel: .warning)
        ]
        let file = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
            .appendingPathComponent("app.log")
        do {
            try destinations.append(LoggerFactory.fileLoggerDestination(fileURL: file, fileOverride: false))
        } catch {
            let message = DeploymentDiagnostic.message(error)
            FileHandle.standardError.write(Data("[deploy] Cannot open log file — \(message)\n".utf8))
        }
        return try? LoggerWrapperFactory.makeLoggerKit(for: "deploy", destinations: destinations)
    }

    private var sensitiveArguments: [String] {
        let flags = [
            "--sentry-auth-token",
            "--private-key",
            "--private-key-id",
            "--issuer-id",
            "--keychain-password"
        ]
        let args = CommandLine.arguments
        return args.indices.compactMap { index in
            let parts = args[index].split(separator: "=", maxSplits: 1)
            guard let flag = parts.first, flags.contains(String(flag)) else { return nil }

            if parts.count == 2 {
                return String(parts[1])
            }
            return index + 1 < args.count ? args[index + 1] : nil
        }
    }
}

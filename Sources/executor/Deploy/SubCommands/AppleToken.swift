import ArgumentParser
import DeployKit
import ExecutorCore
import Foundation
import LoggingKitWrapper
import Path

enum AppleToken {
    struct Default: ParsableCommandEmpty {
        static let configuration = CommandConfiguration(
            commandName: "apple-token",
            abstract: "Debug helpers for the App Store Connect API credentials resolver.",
            discussion: """
            Drives the same credential resolution as `deploy run` / `deploy notarize` without \
            performing any archive or upload work. Useful for smoke-testing the override flags \
            and environment-variable fallbacks before a real deploy.
            """,
            subcommands: [Resolve.self],
            defaultSubcommand: Resolve.self
        )
    }

    struct Resolve: LoggedDeployCommand {
        static let configuration = CommandConfiguration(
            commandName: "resolve",
            abstract: "Resolve App Store Connect API credentials and print the result.",
            discussion: """
            Creates a temporary upload key using the same logic as deploy. Use --keep-files \
            to copy it to the chosen directory for inspection. Existing files are preserved.
            """
        )

        @Option(
            help: """
            Directory containing fastlane.json and the destination for --keep-files.
            """,
            completion: .directory,
            transform: { try AbsolutePath(validating: $0, relativeTo: .currentWorkingDirectory) }
        )
        var directory: AbsolutePath = .currentWorkingDirectory

        @Flag(
            help: """
            Keep a copy of the generated P8 for inspection. Refuses to overwrite existing files.
            """
        )
        var keepFiles: Bool = false

        @Flag(help: "Enable verbose logging for each resolution step.")
        var verbose: Bool = false

        @OptionGroup(title: "Apple API credentials")
        var appleAPI: AppleAPICredentialsOptions

        func run(logger: (any LoggerWrapper)?) async throws {
            let operation: any AppleAPITokenOperation = switch appleAPI.credentialsSource {
            case .fastlane:
                AppleAPITokenOperationFactory.make(
                    directory: directory,
                    verbose: verbose
                )
            case .appleDeveloperAPI:
                AppleAPITokenOperationFactory.makeAppleDeveloperAPI(
                    directory: directory,
                    verbose: verbose,
                    overrides: appleAPI.asTokenOverrides
                )
            }

            let token = try operation.loadFastlaneAPIToken()
            let generated = operation.directory.appending(component: "AuthKey_\(token.keyID).p8")
            let keyP8 = keepFiles ? directory.appending(component: generated.basename) : generated
            if keepFiles {
                do {
                    guard !FileManager.default.fileExists(atPath: keyP8.pathString) else {
                        throw ValidationError("Refusing to overwrite an existing P8 file.")
                    }

                    try FileManager.default.copyItem(at: generated.path, to: keyP8.path)
                } catch {
                    try operation.unloadFastlaneAPIToken()
                    throw error
                }
            }
            try operation.unloadFastlaneAPIToken()
            print("keyID=\(token.keyID)")
            print("issuerID=\(token.issuerID)")
            print("p8=\(keyP8.pathString)")
        }
    }
}

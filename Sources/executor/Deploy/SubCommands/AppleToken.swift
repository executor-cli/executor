import ArgumentParser
import DeployKit
import ExecutorCore
import Foundation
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

    struct Resolve: AsyncParsableCommand {
        static let configuration = CommandConfiguration(
            commandName: "resolve",
            abstract: "Resolve App Store Connect API credentials and print the result.",
            discussion: """
            Writes `AuthKey_<keyID>.p8` to the chosen directory using the same logic as a real \
            deploy. By default the file is removed before the command exits; pass `--keep-files` \
            to inspect it manually.
            """
        )

        @Option(
            help: """
            Directory in which `AuthKey_<keyID>.p8` (and any matching `fastlane.json`) is read or \
            written. Defaults to the current working directory.
            """,
            completion: .directory,
            transform: { try AbsolutePath(validating: $0, relativeTo: .currentWorkingDirectory) }
        )
        var directory: AbsolutePath = .currentWorkingDirectory

        @Flag(
            help: """
            Skip the unload step so `AuthKey_<keyID>.p8` (and any matching `fastlane.json`) are \
            preserved for inspection.
            """
        )
        var keepFiles: Bool = false

        @Flag(help: "Enable verbose logging for each resolution step.")
        var verbose: Bool = false

        @OptionGroup(title: "Apple API credentials")
        var appleAPI: AppleAPICredentialsOptions

        func run() async throws {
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
            let keyP8 = directory.appending(component: "AuthKey_\(token.keyID).p8")
            print("keyID=\(token.keyID)")
            print("issuerID=\(token.issuerID)")
            print("p8=\(keyP8.pathString)")

            if !keepFiles {
                try operation.unloadFastlaneAPIToken()
                try operation.deleteFastlaneAPITokenFile()
            }
        }
    }
}

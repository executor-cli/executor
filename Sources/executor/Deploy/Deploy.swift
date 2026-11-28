import ArgumentParser
import Foundation
import Path
import XcodeBuild

struct XcodeDeploy: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "deploy",
        abstract: "A subcommand to install a provisioning and certificate.",
        discussion: "",
        subcommands: [
            XcodeVersions.self,
            Deploy.Run.self,
            Sentry.Default.self,
            Deploy.Notarize.self,
            AppleToken.Default.self
        ]
    )

    func run() async throws {}
}

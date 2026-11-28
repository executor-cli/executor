import ArgumentParser
import Foundation
import Path
import SecurityKit

struct Security: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "security",
        abstract: "A subcommand to install a provisioning and certificate.",
        discussion: "",
        subcommands: [
            PushEncryption.self,
            Encryption.Encrypt.self,
            Encryption.Decrypt.self,
            Match.self,
            Keychain.self
        ]
    )

    func run() async throws {}
}

extension MatchCertType: ExpressibleByArgument {
    public static var allValueStrings: [String] {
        allCases.map(\.rawValue)
    }
}

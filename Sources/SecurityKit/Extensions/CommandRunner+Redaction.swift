import CommandLineKit
import Foundation

extension CommandRunner.Command {
    /// `security` subcommands and the flag each one takes its password after.
    private static let securityPasswordFlags: [String: String] = [
        "create-keychain": "-p",
        "unlock-keychain": "-p",
        "import": "-P",
        "add-generic-password": "-w",
        "set-key-partition-list": "-k"
    ]

    /// The command line with every password masked, safe to print in CI logs.
    ///
    /// `security` passwords follow the flag of their subcommand (see `securityPasswordFlags`);
    /// `openssl` takes them as `pass:<password>`.
    var redactedCommandLine: String {
        let secretFlag = arguments.first.flatMap { Self.securityPasswordFlags[$0] }

        var redacted: [String] = []
        var hideNext = false
        for argument in arguments {
            if hideNext {
                redacted.append("***")
            } else if argument.hasPrefix("pass:") {
                redacted.append("pass:***")
            } else {
                redacted.append(argument)
            }
            hideNext = argument == secretFlag
        }
        return ([executable] + redacted).joined(separator: " ")
    }
}

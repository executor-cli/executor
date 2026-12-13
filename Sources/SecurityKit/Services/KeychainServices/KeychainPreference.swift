import CommandLineKit
import Foundation
import Path

/// Read-only lookups used to protect personal keychains during build operations.
enum KeychainPreference: CaseIterable {
    case login
    case userDefault

    var arguments: [String] {
        switch self {
        case .login: ["login-keychain"]
        case .userDefault: ["default-keychain", "-d", "user"]
        }
    }

    /// The security tool can report a path retrieval error on stderr even with exit code zero.
    /// Check before the string decoder discards stderr or converts invalid UTF-8 to an empty string.
    static func validateOutput(_ result: CommandResult) throws {
        guard result.stderr.isEmpty, String(data: result.stdout, encoding: .utf8) != nil else {
            throw SecurityError.invalidKeychainSearchList
        }
    }

    func read(using command: any SecurityCommand) async throws -> AbsolutePath? {
        do {
            let output = try await command.runSecurityReturnString(using: arguments)
                .trimmingCharacters(in: .whitespacesAndNewlines)
            guard !output.isEmpty, output != "<NULL>" else { return nil }

            return try BuildKeychain.parse(output)
        } catch let CommandError.nonZeroExit(result) where isMissing(result) {
            return nil
        }
    }

    private func isMissing(_ result: CommandResult) -> Bool {
        guard result.exitCode == 1, result.stdout.isEmpty else { return false }

        let operation = self == .login ? "SecKeychainCopyLogin" : "SecKeychainCopyDomainDefault user"
        let message = String(decoding: result.stderr, as: UTF8.self)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let prefix = "security: \(operation): "
        guard message.hasPrefix(prefix) else { return false }

        switch message.dropFirst(prefix.count) {
        case "The specified keychain could not be found.", "A default keychain could not be found.",
             "-25294", "-25307":
            return true
        default:
            return false
        }
    }
}

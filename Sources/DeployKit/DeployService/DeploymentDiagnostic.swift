import CommandLineKit
import Foundation

package enum DeploymentDiagnostic {
    /// Preserve tool diagnostics and exit status without dumping argv, environments or token JSON.
    package static func message(_ error: any Error, secrets: [String] = []) -> String {
        let description: String
        switch error {
        case DeployServiceError.notFoundExportOptionsPlist:
            description = "notFoundExportOptionsPlist — provide --export-options-plist with your export settings"
        case let DeployServiceError.invalidNotarization(id, message, status):
            description = "Apple submission \(id) returned \(status) — \(message)"
        case let CommandError.nonZeroExit(result):
            let output = result.stderr.isEmpty ? result.stdout : result.stderr
            description = "exit \(result.exitCode) — " +
                (String(data: output, encoding: .utf8) ?? "non-UTF8 tool output")
        case let CommandError.uncaughtSignal(signal, _):
            description = "terminated by signal \(signal)"
        case let DecodingError.keyNotFound(key, _):
            description = "Missing JSON field \(key.stringValue)"
        case is DecodingError:
            description = "Invalid JSON response or credential format"
        case let error as LocalizedError:
            description = error.errorDescription ?? String(describing: error)
        default:
            description = String(describing: error)
        }

        return String(redacted(description, secrets: secrets).suffix(4_096))
    }

    /// Redact complete streams before limiting their length so secrets cannot straddle a cut.
    static func redacted(_ description: String, secrets: [String]) -> String {
        let environment = ProcessInfo.processInfo.environment
        let sensitive = [
            "SENTRY_AUTH_TOKEN", "FASTLANE_API_TOKEN_JSON", "KEYCHAIN_PASSWORD",
            "P12_PASSWORD", "KEY_PASSWORD", "ENCRYPTION_SECRET", "AWS_SECRET_ACCESS_KEY",
            "APP_STORE_CONNECT_API_KEY_KEY", "APP_STORE_CONNECT_PRIVATE_KEY",
            "APP_STORE_CONNECT_API_KEY_KEY_ID", "APP_STORE_CONNECT_API_KEY_ISSUER_ID",
            "APP_STORE_CONNECT_KEY_ID", "APP_STORE_CONNECT_ISSUER_ID"
        ]
        let values = secrets + sensitive.compactMap { environment[$0] }
        var text = description
        for secret in values.filter({ !$0.isEmpty }).sorted(by: { $0.count > $1.count }) {
            text = text.replacingOccurrences(of: secret, with: "***")
        }
        let rules = [
            #"(?s)-----BEGIN [^-]*PRIVATE KEY-----.*?(?:-----END [^-]*PRIVATE KEY-----|$)"#,
            #"(?i)(?:--(?:auth-token|auth-string|apiKey|apiIssuer|key-id|issuer|"# +
                #"password|keychain-password|p12-password)|authorization:|bearer)"# +
                #"[=\s]+(?:(?:bearer|basic)\s+)?(?:"[^"]*"|'[^']*'|\S+)"#,
            #"(?i)"(?:key|private_key|token|access_token|authorization|password)"\s*:\s*"(?:\\.|[^"\\])*""#
        ]
        for pattern in rules {
            text = text.replacingOccurrences(of: pattern, with: "***", options: .regularExpression)
        }
        return text.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

import CommandLineKit
import Foundation

/// A safe error for the deployment logger and direct callers. Never retain the raw command or output.
struct AltoolFailure: LocalizedError {
    let errorDescription: String?

    init(status: String, result: CommandResult, secrets: [String]) {
        func sanitized(_ data: Data) -> String {
            DeploymentDiagnostic.redacted(String(decoding: data, as: UTF8.self), secrets: secrets)
        }

        let stderr = sanitized(result.stderr)
        let stdout = sanitized(result.stdout)
        var lines = ["altool \(status)"]
        // Reserve room for the status and both labels within DeploymentDiagnostic's 4096 characters.
        let limit = stderr.isEmpty || stdout.isEmpty ? 3_900 : 1_950
        if !stderr.isEmpty {
            lines.append("stderr: " + Self.excerpt(stderr, limit: limit))
        }
        if !stdout.isEmpty {
            lines.append("stdout: " + Self.excerpt(stdout, limit: limit))
        }
        if lines.count == 1 {
            lines.append("No diagnostic output from altool.")
        }
        self.errorDescription = lines.joined(separator: "\n")
    }

    private static func excerpt(_ text: String, limit: Int) -> String {
        guard text.count > limit else { return text }

        // Preserve Apple's error even if verbose progress surrounds it on both sides.
        let separator = "\n[… truncated …]\n"
        let middle = text.dropFirst(limit / 4).dropLast(limit / 4)
        let lines = middle.split(whereSeparator: \.isNewline)
        let diagnostic = lines.first { $0.localizedCaseInsensitiveContains("ITMS-") }
            ?? lines.first { $0.localizedCaseInsensitiveContains("error") }
        let detail = String((diagnostic ?? "").prefix(limit / 2))
        let edge = (limit - detail.count) / 2
        let excerpt = detail.isEmpty ? separator : separator + detail + separator
        return String(text.prefix(edge)) + excerpt + String(text.suffix(edge))
    }
}

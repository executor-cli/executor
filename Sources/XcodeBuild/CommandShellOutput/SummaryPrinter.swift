import ExecutorCore
import Foundation

/// Prints, once the command ended, what matters: the result, the counts, every error and test failure with
/// its
/// location, the warnings (first ``maximumWarnings``) and where the full log is.
final class SummaryPrinter: OutputLineHandler {
    static let maximumWarnings = 20

    private let collector: DiagnosticsCollector
    private let logPath: AbsolutePath
    private let colored: Bool
    private let write: (String) -> Void

    init(
        collector: DiagnosticsCollector,
        logPath: AbsolutePath,
        colored: Bool,
        write: @escaping (String) -> Void = { print($0) }
    ) {
        self.collector = collector
        self.logPath = logPath
        self.colored = colored
        self.write = write
    }

    func handle(lines: [String], from stream: OutputStreamKind) {}

    func end() {
        // Nothing to sum up for tools without results nor diagnostics (docc merge, ...).
        guard collector.result != nil || !collector.diagnostics.isEmpty else { return }

        write(Self.summary(of: collector, logPath: logPath, colored: colored))
    }

    static func summary(of collector: DiagnosticsCollector, logPath: AbsolutePath, colored: Bool) -> String {
        let errors = collector.diagnostics.filter { $0.kind == .error }
        let failures = collector.diagnostics.filter { $0.kind == .testFailure }
        let warnings = collector.diagnostics.filter { $0.kind == .warning }

        let counts = [
            plural(errors.count, "error"),
            plural(failures.count, "test failure"),
            plural(warnings.count, "warning")
        ].joined(separator: " · ")
        var lines = ["", "── " + [collector.result, counts].compactMap(\.self).joined(separator: " · ")]
        lines += (errors + failures).map { line(for: $0, symbol: "✖", color: "31", colored: colored) }
        lines += warnings.prefix(maximumWarnings).map { line(
            for: $0,
            symbol: "⚠",
            color: "33",
            colored: colored
        ) }
        if warnings.count > maximumWarnings {
            lines.append("  … and \(warnings.count - maximumWarnings) more warnings")
        }
        lines.append("Full log: \(logPath.pathString)")
        return lines.joined(separator: "\n")
    }

    private static func line(
        for diagnostic: XcodeBuildDiagnostic,
        symbol: String,
        color: String,
        colored: Bool
    ) -> String {
        let prefix = colored ? "\u{1B}[\(color)m\(symbol)\u{1B}[0m" : symbol
        let place = [diagnostic.test, diagnostic.location.map(relativeToCurrentDirectory)]
            .compactMap(\.self)
            .joined(separator: " ")
        return place.isEmpty ? "\(prefix) \(diagnostic.message)" : "\(prefix) \(place): \(diagnostic.message)"
    }

    /// `CalculatorKit/Arithmetic.swift:21:30` instead of the absolute path, when under the current directory
    /// (xcodebuild may report `/tmp/…` for `/private/tmp/…`).
    static func relativeToCurrentDirectory(_ location: String) -> String {
        let current = FileManager.default.currentDirectoryPath
        let resolved = URL(fileURLWithPath: current).resolvingSymlinksInPath().path
        let unprivate = resolved
            .hasPrefix("/private/") ? String(resolved.dropFirst("/private".count)) : resolved
        for directory in [current, resolved, unprivate] where location.hasPrefix(directory + "/") {
            return String(location.dropFirst(directory.count + 1))
        }
        return location
    }

    private static func plural(_ count: Int, _ noun: String) -> String {
        "\(count) \(noun)\(count == 1 ? "" : "s")"
    }
}

/// A failed xcodebuild / docc run. Its description is short: the diagnostics were just printed in the
/// summary,
/// and the full output is in the log (no stderr dump).
public struct XcodeBuildFailure: Error, CustomStringConvertible, LocalizedError {
    public let command: String
    public let exitCode: Int32
    public let result: String?
    public let diagnostics: [XcodeBuildDiagnostic]
    public let logPath: AbsolutePath

    public var description: String {
        let errors = diagnostics.count { $0.kind == .error }
        let failures = diagnostics.count { $0.kind == .testFailure }
        let found = errors + failures == 0
            ? "no error found in the output"
            : "\(errors) error(s), \(failures) test failure(s), see the summary above"
        return "\(command) exited with \(exitCode)\(result.map { " (\($0))" } ?? ""): \(found). "
            + "Full log: \(logPath.pathString)"
    }

    public var errorDescription: String? {
        description
    }
}

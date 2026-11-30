import ExecutorCore
import Foundation
@preconcurrency import XcbeautifyLib

/// Logs, formats and prints the lines of one run, then the summary of its errors and warnings.
///
/// stdout and stderr arrive on different threads: everything goes through `lock`.
final class XcodeBuildOutputPrinter: @unchecked Sendable {
    let logPath: AbsolutePath
    private let log: FileHandle
    private let standardOutputFormatter: XCBeautifier?
    private let standardErrorFormatter: XCBeautifier?
    private let quiet: Bool
    private let lock = NSLock()
    private var errors: [String] = []
    private var warnings: [String] = []
    private let maximumPrintedWarnings = 20

    /// - Parameter renderer: `nil` prints the lines unformatted.
    init(logPath: AbsolutePath, renderer: Renderer?, colored: Bool, quiet: Bool) throws {
        try FileManager.default.createDirectory(
            at: logPath.parentDirectory.path,
            withIntermediateDirectories: true
        )
        FileManager.default.createFile(atPath: logPath.pathString, contents: nil)
        self.log = try FileHandle(forWritingTo: logPath.path)
        self.logPath = logPath
        self.quiet = quiet
        func formatter(preservingUnbeautifiedLines: Bool) -> XCBeautifier? {
            renderer.map {
                XCBeautifier(
                    colored: colored,
                    renderer: $0,
                    preserveUnbeautifiedLines: preservingUnbeautifiedLines
                ) { nil }
            }
        }
        self.standardOutputFormatter = formatter(preservingUnbeautifiedLines: false)
        self.standardErrorFormatter = formatter(preservingUnbeautifiedLines: true)
    }

    var errorCount: Int {
        lock.withLock { errors.count }
    }

    func print(_ line: String, fromStandardError: Bool) {
        lock.withLock {
            // A log that cannot be written must not stop the build.
            try? log.write(contentsOf: Data((line + "\n").utf8))
            let diagnostic = XcodeBuildDiagnostic(line: line)
            record(diagnostic)
            if quiet, diagnostic == nil, !XcodeBuildDiagnostic.isResult(line) {
                return
            }
            let formatter = fromStandardError ? standardErrorFormatter : standardOutputFormatter
            guard let output = formatter.map({ $0.format(line: line) }) ?? line else { return }

            Swift.print(output)
        }
    }

    func printSummary() {
        lock.withLock {
            try? log.close()
            guard !errors.isEmpty || !warnings.isEmpty else { return }

            var lines = ["", "── \(errors.count) error(s), \(warnings.count) warning(s)"]
            lines += errors.map { "✖ \($0)" }
            lines += warnings.prefix(maximumPrintedWarnings).map { "⚠ \($0)" }
            if warnings.count > maximumPrintedWarnings {
                lines.append("… \(warnings.count - maximumPrintedWarnings) more warning(s) in the log")
            }
            lines.append("Full log: \(logPath.pathString)")
            Swift.print(lines.joined(separator: "\n"))
        }
    }

    private func record(_ diagnostic: XcodeBuildDiagnostic?) {
        switch diagnostic {
        case let .error(text) where !Self.contains(text, in: errors): errors.append(text)
        case let .warning(text) where !Self.contains(text, in: warnings): warnings.append(text)
        default: break
        }
    }

    private static func contains(_ text: String, in diagnostics: [String]) -> Bool {
        diagnostics.contains { $0.caseInsensitiveCompare(text) == .orderedSame }
    }
}

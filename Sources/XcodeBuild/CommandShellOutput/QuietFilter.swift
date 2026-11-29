import Foundation

/// `--quiet` / `--quieter`: forwards only what matters, decided on the raw line. The source shown under a
/// kept
/// compiler diagnostic goes through too: the whole Swift snippet, or clang's two lines (source and caret).
final class QuietFilter: OutputLineHandler {
    private static let clangContext = 2

    private enum Context {
        case none
        /// Right after a kept diagnostic, before its first context line.
        case started
        case swiftSnippet
        case clang(left: Int)
    }

    private let verbosity: XcodeBuildOutputSettings.Verbosity
    private let next: any OutputLineHandler
    private var context: [OutputStreamKind: Context] = [:]

    init(verbosity: XcodeBuildOutputSettings.Verbosity, next: any OutputLineHandler) {
        self.verbosity = verbosity
        self.next = next
    }

    func handle(lines: [String], from stream: OutputStreamKind) {
        guard verbosity != .all else { return next.handle(lines: lines, from: stream) }

        let kept = lines.filter { line in
            if isContext(line, of: stream) {
                return true
            }
            guard isKept(line) else { return false }

            context[stream] = XcodeBuildDiagnostic.parse(line)?.file != nil ? .started : .none
            return true
        }
        if !kept.isEmpty {
            next.handle(lines: kept, from: stream)
        }
    }

    func end() {
        next.end()
    }

    private func isContext(_ line: String, of stream: OutputStreamKind) -> Bool {
        let isSnippet = SwiftDiagnosticSnippet.isSnippetLine(line)
        switch context[stream, default: .none] {
        case .started:
            context[stream] = isSnippet ? .swiftSnippet : .clang(left: Self.clangContext - 1)
            return true
        case .swiftSnippet where isSnippet:
            return true
        case let .clang(left) where left > 0:
            context[stream] = .clang(left: left - 1)
            return true
        default:
            context[stream] = .none
            return false
        }
    }

    private func isKept(_ line: String) -> Bool {
        if XcodeBuildDiagnostic.result(in: line) != nil || Self.isTestOutcome(line) {
            return true
        }
        switch XcodeBuildDiagnostic.parse(line)?.kind {
        case .error, .testFailure:
            return true
        case .warning:
            return verbosity == .warningsAndErrors
        case nil:
            return false
        }
    }

    /// Failed test results and the `Executed N tests` totals.
    private static func isTestOutcome(_ line: String) -> Bool {
        (line.hasPrefix("Test Case '") && line.contains("' failed"))
            || line.hasPrefix("✘ Test ")
            || line.trimmingCharacters(in: .whitespaces).hasPrefix("Executed ")
    }
}

/// Prints lines to stdout.
final class ConsolePrinter: OutputLineHandler {
    private let write: (String) -> Void

    init(write: @escaping (String) -> Void = { print($0) }) {
        self.write = write
    }

    func handle(lines: [String], from stream: OutputStreamKind) {
        write(lines.joined(separator: "\n"))
    }

    func end() {}
}

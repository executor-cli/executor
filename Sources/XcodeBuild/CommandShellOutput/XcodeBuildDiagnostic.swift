import Foundation

/// An error, warning or test failure found in xcodebuild / swift output.
public struct XcodeBuildDiagnostic: Equatable, Sendable {
    public enum Kind: String, Sendable {
        case error
        case warning
        case testFailure = "test failure"
    }

    public let kind: Kind
    public let message: String
    public let file: String?
    public let line: Int?
    public let column: Int?
    /// The failing test, for ``Kind/testFailure``.
    public let test: String?

    public init(
        kind: Kind,
        message: String,
        file: String? = nil,
        line: Int? = nil,
        column: Int? = nil,
        test: String? = nil
    ) {
        self.kind = kind
        self.message = message
        self.file = file
        self.line = line
        self.column = column
        self.test = test
    }

    /// `file:line:column` when known.
    public var location: String? {
        guard let file else { return nil }

        return [file, line.map(String.init), column.map(String.init)].compactMap(\.self)
            .joined(separator: ":")
    }
}

extension XcodeBuildDiagnostic {
    // `/path/File.swift:15: error: -[Module.Class test] : reason` (Darwin) or `… error: Class.test : reason` (Linux)
    private nonisolated(unsafe) static let xcTestFailure =
        #/^(?<file>.+?\.[A-Za-z0-9]+):(?<line>\d+): error: (?<test>-\[[^\]]+\]|[\w.]+) : (?<message>.+)$/#
    // `/path/File.swift:17:10: warning: message (in target 'X' from project 'Y')`
    private nonisolated(unsafe) static let compiler =
        #/^(?<file>.+?\.[A-Za-z0-9]+):(?<line>\d+)(?::(?<column>\d+))?: (?<kind>error|warning): (?<message>.+)$/#
    /// `✘ Test name() recorded an issue at File.swift:16:9: Expectation failed: …`
    private nonisolated(unsafe) static let swiftTestingIssue =
        #/^✘ Test (?<test>.+?) recorded an issue at (?<file>[^:]+):(?<line>\d+):(?<column>\d+): (?<message>.+)$/#
    // `error: …`, `xcodebuild: error: …`, `clang: error: …`
    private nonisolated(unsafe) static let toolDiagnostic = #/^(?:[\w.-]+: )?(?<kind>error|warning): (?<message>.+)$/#

    /// The diagnostic `line` reports, or `nil` for any other line (including the source snippets the compiler
    /// prints under a diagnostic, and timestamped tool logs).
    static func parse(_ line: String) -> XcodeBuildDiagnostic? {
        if let match = line.wholeMatch(of: xcTestFailure) {
            return XcodeBuildDiagnostic(
                kind: .testFailure,
                message: String(match.message),
                file: String(match.file),
                line: Int(match.line),
                test: String(match.test)
            )
        }
        if let match = line.wholeMatch(of: compiler) {
            return XcodeBuildDiagnostic(
                kind: match.kind == "error" ? .error : .warning,
                message: withoutTargetSuffix(String(match.message)),
                file: String(match.file),
                line: Int(match.line),
                column: match.column.flatMap { Int($0) }
            )
        }
        if let match = line.wholeMatch(of: swiftTestingIssue) {
            return XcodeBuildDiagnostic(
                kind: .testFailure,
                message: String(match.message),
                file: String(match.file),
                line: Int(match.line),
                column: Int(match.column),
                test: String(match.test)
            )
        }
        if let match = line.wholeMatch(of: toolDiagnostic) {
            return XcodeBuildDiagnostic(
                kind: match.kind == "error" ? .error : .warning,
                message: String(match.message)
            )
        }
        return nil
    }

    /// The `** BUILD FAILED **` / `** TEST SUCCEEDED **` result line, without the stars.
    static func result(in line: String) -> String? {
        guard line.hasPrefix("** "), line.hasSuffix(" **"), line.count > 6 else { return nil }

        return String(line.dropFirst(3).dropLast(3))
    }

    private static func withoutTargetSuffix(_ message: String) -> String {
        guard let range = message.range(
            of: #" \(in target '[^']*' from project '[^']*'\)$"#,
            options: .regularExpression
        )
        else { return message }

        return String(message[..<range.lowerBound])
    }

    /// Same diagnostic printed again by another build step (case and target suffix aside).
    fileprivate var deduplicationKey: String {
        [kind.rawValue, file ?? "", line.map(String.init) ?? "", message.lowercased()].joined(separator: "|")
    }
}

/// Records every diagnostic and the result line, de-duplicated, from the raw (unformatted) lines.
final class DiagnosticsCollector: OutputLineHandler {
    private(set) var diagnostics: [XcodeBuildDiagnostic] = []
    private(set) var result: String?
    private var seen: Set<String> = []

    func handle(lines: [String], from stream: OutputStreamKind) {
        for line in lines {
            if let result = XcodeBuildDiagnostic.result(in: line) {
                self.result = result
            } else if let diagnostic = XcodeBuildDiagnostic.parse(line),
                      seen.insert(diagnostic.deduplicationKey).inserted {
                diagnostics.append(diagnostic)
            }
        }
    }

    func end() {}

    func count(of kind: XcodeBuildDiagnostic.Kind) -> Int {
        diagnostics.count { $0.kind == kind }
    }
}

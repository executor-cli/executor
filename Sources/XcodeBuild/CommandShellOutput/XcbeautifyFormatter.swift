import Foundation
@preconcurrency import XcbeautifyLib

/// Formats lines with xcbeautify, one beautifier per stream so stdout and stderr lines never mix.
///
/// xcbeautify reads the two lines after a compiler diagnostic through `additionalLines`, expecting clang's
/// source
/// line and caret. Swift 6 prints a snippet instead (`19 | …`, `21 | code`, `   | `- error: …`), so for a
/// Swift
/// snippet it gets the diagnostic's own source line and its marker. The last lines of a stream are held back
/// until
/// more lines arrive or the stream ends, so a snippet split across pipe chunks is still whole. Unrecognised
/// stdout
/// lines are dropped (that is the beautification); unrecognised stderr lines are kept.
final class XcbeautifyFormatter: OutputLineHandler {
    /// Longer than a Swift snippet with a note or two.
    private static let lookahead = 12

    /// The lines of one stream not formatted yet; `additionalLines` reads from it.
    private final class LineQueue {
        var lines: [String] = []
        private var snippet: [String] = []

        func pop() -> String? {
            if !snippet.isEmpty {
                return snippet.removeFirst()
            }
            return lines.isEmpty ? nil : lines.removeFirst()
        }

        /// When `line` is a diagnostic followed by a Swift snippet, takes the snippet out of the queue and
        /// keeps
        /// the two lines xcbeautify should print under it.
        func prepare(for line: String) {
            snippet = []
            guard let diagnosticLine = XcodeBuildDiagnostic.parse(line)?.line else { return }

            let block = Array(lines.prefix { SwiftDiagnosticSnippet.isSnippetLine($0) })
            guard !block.isEmpty else { return }

            lines.removeFirst(block.count)
            snippet = SwiftDiagnosticSnippet.essentialLines(of: block, line: diagnosticLine)
        }
    }

    private struct Stream {
        /// xcbeautify shares lazily compiled XCRegex instances across all parsers.
        /// Concurrent first use can release the same Foundation regex twice on Linux.
        private static let parserLock = NSLock()

        let queue = LineQueue()
        let beautifier: XCBeautifier

        init(renderer: Renderer, colored: Bool, preserveUnbeautifiedLines: Bool) {
            let queue = queue
            self.beautifier = XCBeautifier(
                colored: colored,
                renderer: renderer,
                preserveUnbeautifiedLines: preserveUnbeautifiedLines,
                additionalLines: queue.pop
            )
        }

        func format(keeping kept: Int) -> [String] {
            var formatted: [String] = []
            while queue.lines.count > kept, let line = queue.pop() {
                queue.prepare(for: line)
                let output = Self.parserLock.withLock { beautifier.format(line: line) }
                if let output {
                    formatted.append(output)
                }
            }
            return formatted
        }
    }

    private let next: any OutputLineHandler
    private let streams: [OutputStreamKind: Stream]

    init(renderer: Renderer, colored: Bool, next: any OutputLineHandler) {
        self.next = next
        self.streams = [
            .standardOutput: Stream(renderer: renderer, colored: colored, preserveUnbeautifiedLines: false),
            .standardError: Stream(renderer: renderer, colored: colored, preserveUnbeautifiedLines: true)
        ]
    }

    func handle(lines: [String], from stream: OutputStreamKind) {
        guard let state = streams[stream] else { return }

        state.queue.lines += lines
        forward(state.format(keeping: Self.lookahead), from: stream)
    }

    func end() {
        for kind in [OutputStreamKind.standardOutput, .standardError] {
            if let state = streams[kind] {
                forward(state.format(keeping: 0), from: kind)
            }
        }
        next.end()
    }

    private func forward(_ lines: [String], from stream: OutputStreamKind) {
        guard !lines.isEmpty else { return }

        next.handle(lines: lines, from: stream)
    }
}

/// The source snippet Swift 6 prints under a diagnostic.
enum SwiftDiagnosticSnippet {
    /// `21 | code`, `   | `- error: …`, `19 | ` (line numbers are right-aligned).
    static func isSnippetLine(_ line: String) -> Bool {
        let afterNumber = line.drop { $0 == " " }.drop(while: \.isNumber)
        return afterNumber.hasPrefix(" |") || afterNumber.hasPrefix("|")
    }

    /// The `line` source line and the marker under it, or the first two snippet lines when not found.
    static func essentialLines(of block: [String], line: Int) -> [String] {
        let sourceIndex = block.firstIndex { $0.drop { $0 == " " }.hasPrefix("\(line) |") }
        guard let sourceIndex else { return Array(block.prefix(2)) }

        let marker = block[(sourceIndex + 1)...].first { $0.contains("`-") || $0.contains("^") }
        return [block[sourceIndex]] + (marker.map { [$0] } ?? [])
    }
}

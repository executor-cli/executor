import Foundation

/// The process stream a line was read from.
enum OutputStreamKind: Sendable {
    case standardOutput
    case standardError
}

/// A step of the xcodebuild output pipeline: receives complete lines (no trailing newline) in order.
///
/// Steps are decorators: each one does a single job and forwards to the next. ``OutputLinePipeline``
/// serializes
/// every call, so a step never runs concurrently with itself and needs no locking of its own.
protocol OutputLineHandler: AnyObject {
    func handle(lines: [String], from stream: OutputStreamKind)

    /// Called once, after both streams ended.
    func end()
}

/// Forwards every line to each handler, in order.
final class OutputLineFanOut: OutputLineHandler {
    private let handlers: [any OutputLineHandler]

    init(_ handlers: [any OutputLineHandler]) {
        self.handlers = handlers
    }

    func handle(lines: [String], from stream: OutputStreamKind) {
        handlers.forEach { $0.handle(lines: lines, from: stream) }
    }

    func end() {
        handlers.forEach { $0.end() }
    }
}

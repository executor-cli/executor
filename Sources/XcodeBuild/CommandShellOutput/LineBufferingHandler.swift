import CommandLineKit
import Foundation

/// Joins the stdout and stderr of one process into a single ordered line pipeline.
///
/// Calls from both streams are serialized under one lock, and `next.end()` runs once, after both streams
/// ended.
final class OutputLinePipeline: @unchecked Sendable {
    private let next: any OutputLineHandler
    private let lock = NSLock()
    private var openStreams = 2

    init(next: any OutputLineHandler) {
        self.next = next
    }

    /// The handler to give `CommandRunner` for `stream`.
    func handler(for stream: OutputStreamKind) -> any CommandShellDataHandler {
        LineBufferingHandler(stream: stream, pipeline: self)
    }

    fileprivate func deliver(_ lines: [String], from stream: OutputStreamKind) {
        guard !lines.isEmpty else { return }

        lock.lock()
        defer { lock.unlock() }
        next.handle(lines: lines, from: stream)
    }

    fileprivate func streamEnded() {
        lock.lock()
        defer { lock.unlock() }
        openStreams -= 1
        if openStreams == 0 {
            next.end()
        }
    }
}

/// Turns pipe chunks into complete lines: a line cut across two chunks is kept until its newline arrives, and
/// the
/// last line without a newline is delivered when the stream ends.
final class LineBufferingHandler: CommandShellDataHandler, @unchecked Sendable {
    private let stream: OutputStreamKind
    private let pipeline: OutputLinePipeline
    private var pending = Data()

    fileprivate init(stream: OutputStreamKind, pipeline: OutputLinePipeline) {
        self.stream = stream
        self.pipeline = pipeline
    }

    /// CommandLineKit calls one handler serially, so `pending` needs no lock.
    func handle(_ data: Data) throws {
        pending.append(data)
        guard let lastNewline = pending.lastIndex(of: UInt8(ascii: "\n")) else { return }

        let complete = pending[pending.startIndex ..< lastNewline]
        pending = Data(pending[pending.index(after: lastNewline)...])
        pipeline.deliver(Self.lines(in: complete), from: stream)
    }

    func end() {
        if !pending.isEmpty {
            pipeline.deliver(Self.lines(in: pending), from: stream)
            pending = Data()
        }
        pipeline.streamEnded()
    }

    /// Splits on the newline byte, not on `Character`: "\r\n" is a single `Character`, and a newline byte
    /// never
    /// occurs inside a multi-byte UTF-8 sequence.
    private static func lines(in data: Data) -> [String] {
        data.split(separator: UInt8(ascii: "\n"), omittingEmptySubsequences: false).map { line in
            let trimmed = line.last == UInt8(ascii: "\r") ? line.dropLast() : line
            return String(decoding: trimmed, as: UTF8.self)
        }
    }
}

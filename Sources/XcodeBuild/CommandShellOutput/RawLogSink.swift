import ExecutorCore
import Foundation

/// Writes every line, unformatted and in the order it arrived from stdout and stderr, to one log file that is
/// replaced on each run.
final class RawLogSink: OutputLineHandler {
    let path: AbsolutePath
    private let fileHandle: FileHandle

    init(path: AbsolutePath) throws {
        try FileManager.default.createDirectory(
            at: path.parentDirectory.path,
            withIntermediateDirectories: true
        )
        FileManager.default.createFile(atPath: path.pathString, contents: nil)
        self.fileHandle = try FileHandle(forWritingTo: path.path)
        self.path = path
    }

    func handle(lines: [String], from stream: OutputStreamKind) {
        // A log that cannot be written must not stop the build.
        try? fileHandle.write(contentsOf: Data((lines.joined(separator: "\n") + "\n").utf8))
    }

    func end() {
        try? fileHandle.close()
    }
}

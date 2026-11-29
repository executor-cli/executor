import ExecutorCore
import Foundation

/// Writes every line, unformatted and in the order it arrived from stdout and stderr, to one log file.
///
/// The file is replaced by the first run of an executor process and appended to by the next ones (`archive`
/// and
/// `docc-multiplatform` run xcodebuild several times).
final class RawLogSink: OutputLineHandler {
    private static let lock = NSLock()
    private nonisolated(unsafe) static var openedPaths: Set<String> = []

    let path: AbsolutePath
    private let fileHandle: FileHandle

    init(path: AbsolutePath) throws {
        try FileManager.default.createDirectory(
            at: path.parentDirectory.path,
            withIntermediateDirectories: true
        )
        let isFirstRun = Self.lock.withLock { Self.openedPaths.insert(path.pathString).inserted }
        if isFirstRun || !FileManager.default.fileExists(atPath: path.pathString) {
            FileManager.default.createFile(atPath: path.pathString, contents: nil)
        }
        self.fileHandle = try FileHandle(forWritingTo: path.path)
        try fileHandle.seekToEnd()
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

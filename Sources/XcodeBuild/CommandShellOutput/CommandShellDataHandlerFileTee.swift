import CommandLineKit
import ExecutorCore
import Foundation

struct CommandShellDataHandlerFileTee: CommandShellDataHandler, @unchecked Sendable {
    private let fileHandle: FileHandle
    private let wrapped: any CommandShellDataHandler

    init(
        wrapping wrapped: any CommandShellDataHandler,
        fileURL: AbsolutePath,
        fileManager: FileManagerProtocol = FileManager.default
    ) throws {
        if !fileManager.fileExists(atPath: fileURL.pathString) {
            fileManager.createFile(atPath: fileURL.pathString, contents: nil, attributes: nil)
        }
        let handle = try FileHandle(forWritingTo: fileURL.path)
        try handle.seekToEnd()
        self.fileHandle = handle
        self.wrapped = wrapped
    }

    func handle(_ data: Data) throws {
        try fileHandle.write(contentsOf: data)
        try wrapped.handle(data)
    }
}

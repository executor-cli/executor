import Foundation
import LoggerKit
#if canImport(Darwin)
import Darwin
#else
import Glibc
#endif

/// LoggerKit's file destination queues writes. A CLI can exit before the last entry reaches disk.
final class CommandFileLog: LoggerDestination {
    let id = "file"
    let minimumLevel: LogLevel = .debug
    let rules: [any LogRule] = []

    private let formatter = LoggerFactory.defaultLogFormatter(colorize: false)
    private let handle: FileHandle
    private let lock = NSLock()

    init() throws {
        let descriptor = open("app.log", O_WRONLY | O_APPEND | O_CREAT | O_CLOEXEC | O_NOFOLLOW, 0o600)
        guard descriptor >= 0 else {
            throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO)
        }

        self.handle = FileHandle(fileDescriptor: descriptor, closeOnDealloc: true)
    }

    func log(_ entry: LogEntry) {
        guard shouldLog(entry) else { return }

        let line = Data((formatter.format(entry) + "\n").utf8)
        lock.withLock {
            try? handle.write(contentsOf: line)
        }
    }
}

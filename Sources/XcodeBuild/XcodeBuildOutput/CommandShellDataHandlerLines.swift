import CommandLineKit
import Foundation

/// Hands over whole lines: a chunk from the pipe can end in the middle of a line (or of a UTF-8 character).
final class CommandShellDataHandlerLines: CommandShellDataHandler, @unchecked Sendable {
    private let onLine: @Sendable (String) -> Void
    private var pending = Data()

    init(onLine: @escaping @Sendable (String) -> Void) {
        self.onLine = onLine
    }

    func handle(_ data: Data) throws {
        pending.append(data)
        while let newline = pending.firstIndex(of: UInt8(ascii: "\n")) {
            emit(pending[pending.startIndex ..< newline])
            pending.removeSubrange(pending.startIndex ... newline)
        }
    }

    func end() {
        if !pending.isEmpty {
            emit(pending)
        }
        pending.removeAll()
    }

    private func emit(_ line: Data) {
        // Lossy on purpose: a line with invalid UTF-8 is still printed and logged.
        // swiftlint:disable:next optional_data_string_conversion
        var text = String(decoding: line, as: UTF8.self)
        if text.hasSuffix("\r") {
            text.removeLast()
        }
        onLine(text)
    }
}

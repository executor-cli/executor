import Foundation
import LoggingKitWrapper

/// Test logger that captures `.error` messages so tests can assert that
/// restore failures are reported (instead of being silently swallowed).
final class RecordingLoggerWrapper: LoggerWrapper, @unchecked Sendable {
    private let lock = NSLock()
    private var _errorMessages: [String] = []

    var errorMessages: [String] {
        lock.lock(); defer { lock.unlock() }
        return _errorMessages
    }

    private func record(_ message: LoggerWrapperMessage) {
        let text = String(describing: message)
        lock.lock()
        _errorMessages.append(text)
        lock.unlock()
    }

    func debug<T>(
        for _: T.Type,
        message _: @autoclosure () -> LoggerWrapperMessage,
        metadata _: @autoclosure () -> LoggerWrapperMetadata?,
        file _: String,
        function _: String,
        line _: UInt
    ) {}

    func info<T>(
        for _: T.Type,
        message _: @autoclosure () -> LoggerWrapperMessage,
        metadata _: @autoclosure () -> LoggerWrapperMetadata?,
        file _: String,
        function _: String,
        line _: UInt
    ) {}

    func warning<T>(
        for _: T.Type,
        message _: @autoclosure () -> LoggerWrapperMessage,
        metadata _: @autoclosure () -> LoggerWrapperMetadata?,
        file _: String,
        function _: String,
        line _: UInt
    ) {}

    func error<T>(
        for _: T.Type,
        message: @autoclosure () -> LoggerWrapperMessage,
        metadata _: @autoclosure () -> LoggerWrapperMetadata?,
        file _: String,
        function _: String,
        line _: UInt
    ) {
        record(message())
    }

    func trace<T>(
        for _: T.Type,
        message _: @autoclosure () -> LoggerWrapperMessage,
        metadata _: @autoclosure () -> LoggerWrapperMetadata?,
        file _: String,
        function _: String,
        line _: UInt
    ) {}

    func notice<T>(
        for _: T.Type,
        message _: @autoclosure () -> LoggerWrapperMessage,
        metadata _: @autoclosure () -> LoggerWrapperMetadata?,
        file _: String,
        function _: String,
        line _: UInt
    ) {}

    func critical<T>(
        for _: T.Type,
        message _: @autoclosure () -> LoggerWrapperMessage,
        metadata _: @autoclosure () -> LoggerWrapperMetadata?,
        file _: String,
        function _: String,
        line _: UInt
    ) {}

    func debug(
        _: @autoclosure () -> LoggerWrapperMessage,
        metadata _: @autoclosure () -> LoggerWrapperMetadata?,
        label _: String,
        file _: String,
        function _: String,
        line _: UInt
    ) {}

    func info(
        _: @autoclosure () -> LoggerWrapperMessage,
        metadata _: @autoclosure () -> LoggerWrapperMetadata?,
        label _: String,
        file _: String,
        function _: String,
        line _: UInt
    ) {}

    func warning(
        _: @autoclosure () -> LoggerWrapperMessage,
        metadata _: @autoclosure () -> LoggerWrapperMetadata?,
        label _: String,
        file _: String,
        function _: String,
        line _: UInt
    ) {}

    func error(
        _ message: @autoclosure () -> LoggerWrapperMessage,
        metadata _: @autoclosure () -> LoggerWrapperMetadata?,
        label _: String,
        file _: String,
        function _: String,
        line _: UInt
    ) {
        record(message())
    }

    func trace(
        _: @autoclosure () -> LoggerWrapperMessage,
        metadata _: @autoclosure () -> LoggerWrapperMetadata?,
        label _: String,
        file _: String,
        function _: String,
        line _: UInt
    ) {}

    func notice(
        _: @autoclosure () -> LoggerWrapperMessage,
        metadata _: @autoclosure () -> LoggerWrapperMetadata?,
        label _: String,
        file _: String,
        function _: String,
        line _: UInt
    ) {}

    func critical(
        _: @autoclosure () -> LoggerWrapperMessage,
        metadata _: @autoclosure () -> LoggerWrapperMetadata?,
        label _: String,
        file _: String,
        function _: String,
        line _: UInt
    ) {}
}

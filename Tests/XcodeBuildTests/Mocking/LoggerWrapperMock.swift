import Foundation
import LoggingKitWrapper

final class LoggerWrapperMock: LoggerWrapper, @unchecked Sendable {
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
        message _: @autoclosure () -> LoggerWrapperMessage,
        metadata _: @autoclosure () -> LoggerWrapperMetadata?,
        file _: String,
        function _: String,
        line _: UInt
    ) {}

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
        _: @autoclosure () -> LoggerWrapperMessage,
        metadata _: @autoclosure () -> LoggerWrapperMetadata?,
        label _: String,
        file _: String,
        function _: String,
        line _: UInt
    ) {}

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

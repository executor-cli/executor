import CommandLineKit
import Foundation
@preconcurrency import XcbeautifyLib

enum CommandShellDataHandlerXcbeautifyError: Error {
    case invalidLine
}

struct CommandShellDataHandlerXcbeautify: CommandShellDataHandler, @unchecked Sendable {
    private let formatter: XCBeautifier

    init(
        preserveUnbeautifiedLines: Bool = false
    ) {
        self.formatter = XCBeautifier(
            colored: true,
            renderer: .terminal,
            preserveUnbeautifiedLines: preserveUnbeautifiedLines,
            additionalLines: { nil }
        )
    }

    func handle(_ data: Data) throws {
        let lines = String(decoding: data, as: UTF8.self)
            .split(whereSeparator: \.isNewline)
            .compactMap { formatter.format(line: String($0)) }

        guard !lines.isEmpty else { return }

        print(lines.joined(separator: "\n"))
    }
}

struct CommandShellDataHandlerDefault: CommandShellDataHandler, Sendable {
    init() {}

    func handle(_ data: Data) throws {
        let lines = String(decoding: data, as: UTF8.self)
            .split(whereSeparator: \.isNewline)
            .compactMap { String($0) }

        guard !lines.isEmpty else { return }

        print(lines.joined(separator: "\n"))
    }
}

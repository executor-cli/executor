import Foundation

/// An error or warning read from a raw xcodebuild line (xcbeautify's parser is not public).
enum XcodeBuildDiagnostic: Equatable {
    case error(String)
    case warning(String)

    /// `file:line[:column]: error|warning: message`, also XCTest failures (`file:line: error: -[…] :
    /// message`).
    /// xcodebuild repeats each one at the end, capitalized and with ` (in target 'T' from project 'P')`.
    private nonisolated(unsafe) static let located = #/
        ^(?<location>\S.*?:\d+(?::\d+)?):\ (?<kind>error|warning):\ (?<message>.+?)
        (?:\ \(in\ target\ '[^']*'\ from\ project\ '[^']*'\))?$
    /#
    /// Swift Testing: `✘ Test name() recorded an issue at File.swift:12:5: message`.
    private nonisolated(unsafe) static let swiftTesting = #/
        ^✘\ Test\ (?<test>.+?)\ recorded\ an\ issue\ at\ (?<location>\S+:\d+:\d+):\ (?<message>.+)$
    /#
    /// A tool error without location: `xcodebuild: error: …`, `error: …`.
    private nonisolated(unsafe) static let tool = #/^(?:[\w.-]+: )?error: (?<message>.+)$/#
    private nonisolated(unsafe) static let result = #/^\*\* .+ \*\*$|^(Test Suite|Executed|✔ Test run|✘ Test run)/#

    init?(line: String) {
        if let match = line.wholeMatch(of: Self.located) {
            let text = "\(match.location): \(match.message)"
            self = match.kind == "error" ? .error(text) : .warning(text)
        } else if let match = line.wholeMatch(of: Self.swiftTesting) {
            self = .error("\(match.location): \(match.test): \(match.message)")
        } else if let match = line.wholeMatch(of: Self.tool) {
            self = .error(String(match.message))
        } else {
            return nil
        }
    }

    /// `** BUILD FAILED **`, test suite and test run outcomes: kept by `--quiet`.
    static func isResult(_ line: String) -> Bool {
        line.firstMatch(of: result) != nil
    }
}

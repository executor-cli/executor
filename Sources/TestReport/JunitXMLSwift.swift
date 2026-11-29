import Foundation
import TestifySDK

// articles
// https://bitrise.io/blog/post/code-coverage-for-swift-package-manager-based-apps

public struct JunitXMLSwift: XmlSerializable {
    public var xmlString: String = ""

    private let input: String

    enum JunitXMLSwiftError: Error {
        case data
        case suiteNotFound
    }

    public init(input: String) throws {
        self.input = input
        let bundles = try Self.xcTestBundles(in: input) + Self.swiftTestingBundles(in: input)
        guard !bundles.isEmpty else { throw JunitXMLSwiftError.suiteNotFound }

        let root = TestSuite(
            name: "All tests",
            startDate: bundles.map(\.startDate).min() ?? Date(),
            endDate: bundles.map(\.endDate).max() ?? Date(),
            unexpected: bundles.reduce(0) { $0 + $1.unexpected },
            outcome: bundles.allSatisfy { $0.outcome == .success } ? .success : .failure,
            children: bundles
        )
        let encoder = TestResultJunitEncoder()
        let junitData = try encoder.encode(root)
#if os(Linux)
        self.xmlString = junitData
#else
        var tmp = junitData.split(separator: "\n")
        tmp.remove(at: 0)
        guard let xmlData = tmp.joined(separator: "\n").data(using: .utf8)
        else { throw JunitXMLSwiftError.data }

        let xml = try XMLDocument(data: xmlData)
        self.xmlString = xml.xmlString(options: [.nodePrettyPrint, .nodeCompactEmptyElement])
#endif
    }

    /// `swift test` runs XCTest once per test bundle (Swift 6.4+), so the log holds several `All tests` runs;
    /// Testify decodes one run at a time.
    static func xcTestBundles(in input: String) throws -> [TestSuite] {
        let marker = "Test Suite 'All tests' started"
        var runs: [String] = []
        for line in input.split(separator: "\n", omittingEmptySubsequences: false) {
            if line.contains(marker) || runs.isEmpty {
                runs.append("")
            }
            runs[runs.count - 1] += line + "\n"
        }
        let decoder = RawTestResultDecoder()
        return try runs.compactMap { try decoder.decode($0) }.flatMap(\.children)
    }

    /// Swift Testing results (`✔ Test name() passed after 0.001 seconds.`, `✘ Test name() failed after …`),
    /// with the
    /// first `recorded an issue at File.swift:12:5: reason` line of a test as its failure.
    static func swiftTestingBundles(in input: String) -> [TestSuite] {
        var cases: [TestCase] = []
        var failures: [String: FailureInfo] = [:]
        for rawLine in input.split(separator: "\n") {
            let line = String(rawLine)
            guard let name = swiftTestingName(in: line) else { continue }

            if let failure = swiftTestingFailure(in: line), failures[name] == nil {
                failures[name] = failure
            }
            let passed = line.contains(" passed after ")
            guard passed || line.contains(" failed after ") else { continue }

            cases.append(
                TestCase(
                    moduleName: "Swift Testing",
                    className: "Swift Testing",
                    testName: name,
                    duration: swiftTestingDuration(in: line),
                    outcome: passed ? .success : .failure,
                    failureInfo: passed ? nil : failures[name]
                )
            )
        }
        guard !cases.isEmpty else { return [] }

        let outcome: Outcome = cases.allSatisfy { $0.outcome == .success } ? .success : .failure
        let suite = TestSuite(
            name: "Swift Testing",
            startDate: Date(),
            endDate: Date(),
            unexpected: 0,
            outcome: outcome,
            cases: cases
        )
        return [TestSuite(
            name: "Swift Testing",
            startDate: suite.startDate,
            endDate: suite.endDate,
            unexpected: 0,
            outcome: outcome,
            children: [suite]
        )]
    }

    private static func swiftTestingName(in line: String) -> String? {
        let prefixes = ["✔ Test ", "✘ Test ", "━ Test "]
        guard let prefix = prefixes.first(where: line.hasPrefix) else { return nil }

        let rest = line.dropFirst(prefix.count)
        guard !rest.hasPrefix("run with"), let end = rest.range(of: ") ") else { return nil }

        return String(rest[..<end.lowerBound]) + ")"
    }

    private static func swiftTestingDuration(in line: String) -> TimeInterval {
        guard let after = line.range(of: " after "),
              let seconds = line[after.upperBound...].split(separator: " ").first else { return 0 }

        return TimeInterval(seconds) ?? 0
    }

    private static func swiftTestingFailure(in line: String) -> FailureInfo? {
        guard let at = line.range(of: " recorded an issue at ") else { return nil }

        let location = line[at.upperBound...]
        let parts = location.split(separator: ":", maxSplits: 3, omittingEmptySubsequences: false)
        guard parts.count == 4, let lineNumber = Int(parts[1]) else { return nil }

        return FailureInfo(
            file: String(parts[0]),
            line: lineNumber,
            reason: parts[3].trimmingCharacters(in: .whitespaces)
        )
    }
}

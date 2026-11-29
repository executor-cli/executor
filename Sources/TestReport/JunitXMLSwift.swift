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
        let bundles = Self.xcTestBundles(in: input) + Self.swiftTestingBundles(in: input)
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

    /// XCTest results, from the Darwin (`Test Case '-[Module.Class test]' passed (0.001 seconds).`) or the
    /// Linux
    /// (`Test Case 'Class.test' passed (0.001 seconds)`) output, grouped by class. Failures come from the
    /// `File.swift:15: error: <test> : reason` line printed before the result.
    static func xcTestBundles(in input: String) -> [TestSuite] {
        var casesByClass: [(name: String, cases: [TestCase])] = []
        var failures: [String: FailureInfo] = [:]
        for rawLine in input.split(separator: "\n") {
            let line = String(rawLine)
            if let (test, failure) = xcTestFailure(in: line), failures[test] == nil {
                failures[test] = failure
                continue
            }
            guard let result = xcTestResult(in: line) else { continue }

            let (className, testName) = xcTestNames(result.test)
            let testCase = TestCase(
                moduleName: "XCTest",
                className: className,
                testName: testName,
                duration: result.duration,
                outcome: result.passed ? .success : .failure,
                failureInfo: result.passed ? nil : failures[result.test]
            )
            if let index = casesByClass.firstIndex(where: { $0.name == className }) {
                casesByClass[index].cases.append(testCase)
            } else {
                casesByClass.append((className, [testCase]))
            }
        }
        guard !casesByClass.isEmpty else { return [] }

        let suites = casesByClass.map { entry in
            TestSuite(
                name: entry.name,
                startDate: Date(),
                endDate: Date(),
                unexpected: 0,
                outcome: entry.cases.allSatisfy { $0.outcome == .success } ? .success : .failure,
                cases: entry.cases
            )
        }
        return [TestSuite(
            name: "XCTest",
            startDate: Date(),
            endDate: Date(),
            unexpected: 0,
            outcome: suites.allSatisfy { $0.outcome == .success } ? .success : .failure,
            children: suites
        )]
    }

    private static let xcTestResultRegex = try? Regex(
        #"^Test Case '(.+)' (passed|failed|skipped) \((\d+(?:\.\d+)?) seconds\)"#
    )

    private static func xcTestResult(in line: String)
        -> (test: String, passed: Bool, duration: TimeInterval)? {
        guard let regex = xcTestResultRegex,
              let match = line.firstMatch(of: regex),
              match.count == 4,
              let test = match[1].substring,
              let outcome = match[2].substring,
              let seconds = match[3].substring else { return nil }

        return (String(test), outcome != "failed", TimeInterval(String(seconds)) ?? 0)
    }

    /// `-[Module.Class test]` → (Class, test); `Class.test` → (Class, test).
    private static func xcTestNames(_ test: String) -> (className: String, testName: String) {
        if test.hasPrefix("-["), test.hasSuffix("]") {
            let inner = test.dropFirst(2).dropLast()
            let parts = inner.split(separator: " ", maxSplits: 1)
            let qualifiedClass = parts.first.map(String.init) ?? String(inner)
            let className = qualifiedClass.split(separator: ".").last.map(String.init) ?? qualifiedClass
            return (className, parts.count > 1 ? String(parts[1]) : "")
        }
        guard let dot = test.lastIndex(of: ".") else { return (test, test) }

        return (String(test[..<dot]), String(test[test.index(after: dot)...]))
    }

    private static func xcTestFailure(in line: String) -> (test: String, failure: FailureInfo)? {
        guard let error = line.range(of: ": error: ") else { return nil }

        let location = line[..<error.lowerBound]
        let detail = line[error.upperBound...]
        guard let separator = detail.range(of: " : "),
              let colon = location.lastIndex(of: ":"),
              let lineNumber = Int(location[location.index(after: colon)...]) else { return nil }

        let test = String(detail[..<separator.lowerBound])
        let reason = detail[separator.upperBound...].trimmingCharacters(in: .whitespaces)
        return (test, FailureInfo(file: String(location[..<colon]), line: lineNumber, reason: reason))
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

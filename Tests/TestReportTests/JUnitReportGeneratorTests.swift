import Foundation
import Testing
@testable import TestReport

struct JUnitReportGeneratorTests {
    @Test
    func swiftReportEmitsFixedStepsAndPreservesOutput() throws {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: file) }
        var steps: [String] = []
        let generator = JUnitReportGenerator { steps.append($0.description) }
        try "Test Case 'Calculator.testAdd' passed (0.001 seconds)".write(
            to: file, atomically: true, encoding: .utf8
        )
        let xml = try generator.swift(log: file.path)
        #expect(String(decoding: xml, as: UTF8.self).contains("testAdd"))
        #expect(steps == ["Reading Swift test log", "Generating Swift JUnit report"])

        steps.removeAll()
        try "private-token".write(to: file, atomically: true, encoding: .utf8)
        #expect(throws: JunitXMLSwift.JunitXMLSwiftError.self) { try generator.swift(log: file.path) }
        #expect(steps == ["Reading Swift test log", "Generating Swift JUnit report"])
    }
}

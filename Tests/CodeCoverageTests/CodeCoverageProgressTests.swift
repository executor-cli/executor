import ExecutorCore
import Foundation
import Testing
@testable import CodeCoverage

struct CodeCoverageProgressTests {
    @Test
    func missingArtifactsPreserveErrorsAndReportOnlyTheDiscoveryStep() async throws {
        let directory = try #require(AbsolutePath(argument: FileManager.default.temporaryDirectory.path))
        let cases: [(CodeCoverageFactory.CodeCoverageSwiftType, String, CodeCoverageError)] = [
            (.codecov, "Finding Codecov report", .notFoundCodeCovJson),
            (.llvmCov, "Finding test binaries", .notFoundXCTest),
            (.xcode, "Finding Xcode test results", .notFoundXCTest)
        ]
        for (backend, step, expected) in cases {
            var steps: [String] = []
            do {
                try await CodeCoverageFactory.run(
                    currentDirectory: directory,
                    ignoreFilenameRegex: "private-token",
                    outputFormat: "%.2f",
                    derivedData: UUID().uuidString,
                    codeCoverageType: backend,
                    progress: { steps.append($0.description) }
                )
                Issue.record("Expected a missing artifact error")
            } catch let error as CodeCoverageError {
                #expect(error == expected)
            }
            #expect(steps == [step])
        }
    }
}

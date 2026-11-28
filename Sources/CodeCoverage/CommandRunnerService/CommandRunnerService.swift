import ExecutorCore
import Foundation

protocol CommandRunnerService {
    func xccov(_ xcresultFile: AbsolutePath) async throws -> XcodeBuildCoverage
    func export(
        executorPackageTests: AbsolutePath,
        instrProfile: AbsolutePath,
        ignoreFilenameRegex: String
    ) async throws -> SwiftCoverageReport
}

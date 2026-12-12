import ExecutorCore
import Foundation

/// Factory for creating and running code coverage services.
public enum CodeCoverageFactory {
    public enum CodeCoverageSwiftType: String {
        case llvmCov = "llvm-cov"
        case codecov
        case xcode
    }

    /// Runs code coverage analysis using the specified type and configuration.
    /// - Parameters:
    ///   - currentDirectory: The current working directory.
    ///   - ignoreFilenameRegex: Regular expression pattern for files to ignore.
    ///   - outputFormat: Format string for the coverage output.
    ///   - derivedData: Path to the derived data directory. Defaults to `.build`.
    ///   - verbose: Whether to enable verbose output. Defaults to `false`.
    ///   - codeCoverageType: The type of coverage analysis to run. Defaults to `.codecov`.
    /// - Throws: An error if the coverage analysis fails.
    public static func run(
        currentDirectory: AbsolutePath,
        ignoreFilenameRegex: String,
        outputFormat: String,
        derivedData: String = ".build",
        verbose: Bool = false,
        codeCoverageType: CodeCoverageSwiftType = .codecov
    ) async throws {
        try await run(
            currentDirectory: currentDirectory,
            ignoreFilenameRegex: ignoreFilenameRegex,
            outputFormat: outputFormat,
            derivedData: derivedData,
            codeCoverageType: codeCoverageType,
            progress: {
                if verbose {
                    print("[coverage] \($0)")
                }
            }
        )
    }

    /// The CLI owns log destinations. Only fixed step names cross this boundary.
    package static func run(
        currentDirectory: AbsolutePath,
        ignoreFilenameRegex: String,
        outputFormat: String,
        derivedData: String,
        codeCoverageType: CodeCoverageSwiftType,
        progress: (StaticString) -> Void
    ) async throws {
        let coverage: Double = switch codeCoverageType {
        case .llvmCov:
            try await runLlvmCov(
                currentDirectory: currentDirectory,
                ignoreFilenameRegex: ignoreFilenameRegex,
                derivedData: derivedData,
                progress: progress
            )
        case .codecov:
            try runCodecov(
                currentDirectory: currentDirectory,
                ignoreFilenameRegex: ignoreFilenameRegex,
                derivedData: derivedData,
                progress: progress
            )
        case .xcode:
            try await runXcode(
                currentDirectory: currentDirectory,
                ignoreFilenameRegex: ignoreFilenameRegex,
                derivedData: derivedData,
                progress: progress
            )
        }
        progress("Formatting coverage")
        CodeCoverageOutputFormatDefault(outputFormat: outputFormat).format(coverage)
    }

    static func runLlvmCov(
        currentDirectory: AbsolutePath,
        ignoreFilenameRegex: String,
        derivedData: String,
        progress: (StaticString) -> Void
    ) async throws -> Double {
        let buildFolder = currentDirectory.appending(component: derivedData)

        // if the `arm64-apple-macosx` is selected on debug mode we will no have a test coverage
        // Native build system: one <Package>PackageTests binary. swiftbuild (Swift 6.4+): one bundle per test
        // target.
        progress("Finding test binaries")
        var executorPackageTests = buildFolder.glob(pattern: "debug/**/*PackageTests")
        if executorPackageTests.isEmpty {
            executorPackageTests = buildFolder.glob(pattern: "debug/*.xctest/Contents/MacOS/*")
        }

        guard let executorPackageTest = executorPackageTests.first else {
            throw CodeCoverageError.notFoundXCTest
        }

        progress("Finding profile data")
        let profdataList = buildFolder.glob(pattern: "debug/**/*.profdata")

        guard let profdata = profdataList.first else {
            throw CodeCoverageError.notFoundProfData
        }

        progress("Exporting LLVM coverage")
        return try await CodeCoverageLLVMCov(
            executorPackageTests: executorPackageTest,
            objects: Array(executorPackageTests.dropFirst()),
            instrProfile: profdata,
            ignoreFilenameRegex: ignoreFilenameRegex,
            commandRunnerService: CommandRunnerServiceXcrun()
        )
        .run()
    }

    static func runCodecov(
        currentDirectory: AbsolutePath,
        ignoreFilenameRegex: String,
        derivedData: String,
        progress: (StaticString) -> Void
    ) throws -> Double {
        let buildFolder = currentDirectory.appending(component: derivedData)

        // if the `arm64-apple-macosx` is selected on debug mode we will no have a test coverage
        progress("Finding Codecov report")
        guard let codecovJsonPath = buildFolder.glob(pattern: "debug/codecov/*.json").first else {
            throw CodeCoverageError.notFoundCodeCovJson
        }

        progress("Reading Codecov data")
        return try CodeCoverageCodecov(
            currentDirectory: currentDirectory,
            codecovJsonPath: codecovJsonPath,
            ignoreFilenameRegex: ignoreFilenameRegex,
            coverageCalculator: CoverageCalculatorDefault()
        )
        .run()
    }

    static func runXcode(
        currentDirectory: AbsolutePath,
        ignoreFilenameRegex: String,
        derivedData: String,
        progress: (StaticString) -> Void
    ) async throws -> Double {
        let buildFolder = currentDirectory.appending(component: derivedData)

        // if the `arm64-apple-macosx` is selected on debug mode we will no have a test coverage
        progress("Finding Xcode test results")
        let xcresultFiles = buildFolder.glob(pattern: "**/Logs/Test*/*.xcresult")

        guard let xcresultFile = xcresultFiles.first else {
            throw CodeCoverageError.notFoundXCTest
        }

        progress("Reading Xcode coverage")
        return try await CodeCoverageXcode(
            currentDirectory: currentDirectory,
            xcresultFile: xcresultFile,
            commandRunnerService: CommandRunnerServiceXcrun(),
            ignoreFilenameRegex: ignoreFilenameRegex
        )
        .run()
    }
}

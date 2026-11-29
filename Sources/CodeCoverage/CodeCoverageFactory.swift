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
        switch codeCoverageType {
        case .llvmCov:
            try await runLlvmCov(
                currentDirectory: currentDirectory,
                ignoreFilenameRegex: ignoreFilenameRegex,
                outputFormat: outputFormat,
                derivedData: derivedData,
                verbose: verbose
            )
        case .codecov:
            try runCodecov(
                currentDirectory: currentDirectory,
                ignoreFilenameRegex: ignoreFilenameRegex,
                outputFormat: outputFormat,
                derivedData: derivedData,
                verbose: verbose
            )
        case .xcode:
            try await runXcode(
                currentDirectory: currentDirectory,
                ignoreFilenameRegex: ignoreFilenameRegex,
                outputFormat: outputFormat,
                derivedData: derivedData,
                verbose: verbose
            )
        }
    }

    static func commandRunnerService(verbose: Bool) throws -> any CommandRunnerService {
        CommandRunnerServiceXcrun(
            verbose: verbose
        )
    }

    static func runLlvmCov(
        currentDirectory: AbsolutePath,
        ignoreFilenameRegex: String,
        outputFormat: String,
        derivedData: String = ".build",
        verbose: Bool = false
    ) async throws {
        let buildFolder = currentDirectory.appending(component: derivedData)

        // if the `arm64-apple-macosx` is selected on debug mode we will no have a test coverage
        // Native build system: one <Package>PackageTests binary. swiftbuild (Swift 6.4+): one bundle per test
        // target.
        var executorPackageTests = buildFolder.glob(pattern: "debug/**/*PackageTests")
        if executorPackageTests.isEmpty {
            executorPackageTests = buildFolder.glob(pattern: "debug/*.xctest/Contents/MacOS/*")
        }

        if verbose {
            print("list (count: \(executorPackageTests.count)):")
            executorPackageTests.forEach { print("\t\($0.pathString)") }
        }

        guard let executorPackageTest = executorPackageTests.first else {
            throw CodeCoverageError.notFoundXCTest
        }

        if verbose {
            print("\nselect: \(executorPackageTest.pathString)")
        }

        let profdataList = buildFolder.glob(pattern: "debug/**/*.profdata")

        if verbose {
            print("\nprofdata list (count: \(profdataList.count)):")
            profdataList.forEach { print("\t\($0.pathString)") }
        }

        guard let profdata = profdataList.first else {
            throw CodeCoverageError.notFoundProfData
        }

        if verbose {
            print("\nselect: \(profdata)")
        }

        let coverageLinesValue = try await CodeCoverageLLVMCov(
            executorPackageTests: executorPackageTest,
            objects: Array(executorPackageTests.dropFirst()),
            instrProfile: profdata,
            ignoreFilenameRegex: ignoreFilenameRegex,
            commandRunnerService: commandRunnerService(verbose: verbose)
        )
        .run()

        let codeCoverageOutputFormat = CodeCoverageOutputFormatDefault(outputFormat: outputFormat)
        codeCoverageOutputFormat.format(coverageLinesValue)
    }

    static func runCodecov(
        currentDirectory: AbsolutePath,
        ignoreFilenameRegex: String,
        outputFormat: String,
        derivedData: String = ".build",
        verbose: Bool = false
    ) throws {
        let buildFolder = currentDirectory.appending(component: derivedData)

        // if the `arm64-apple-macosx` is selected on debug mode we will no have a test coverage
        guard let codecovJsonPath = buildFolder.glob(pattern: "debug/codecov/*.json").first else {
            throw CodeCoverageError.notFoundCodeCovJson
        }

        if verbose {
            print(codecovJsonPath.pathString)
        }

        let coverageLinesValue = try CodeCoverageCodecov(
            currentDirectory: currentDirectory,
            codecovJsonPath: codecovJsonPath,
            ignoreFilenameRegex: ignoreFilenameRegex,
            verbose: verbose,
            coverageCalculator: CoverageCalculatorDefault()
        )
        .run()

        let codeCoverageOutputFormat = CodeCoverageOutputFormatDefault(outputFormat: outputFormat)
        codeCoverageOutputFormat.format(coverageLinesValue)
    }

    static func runXcode(
        currentDirectory: AbsolutePath,
        ignoreFilenameRegex: String,
        outputFormat: String,
        derivedData: String = ".build",
        verbose: Bool = false
    ) async throws {
        let buildFolder = currentDirectory.appending(component: derivedData)

        // if the `arm64-apple-macosx` is selected on debug mode we will no have a test coverage
        let xcresultFiles = buildFolder.glob(pattern: "**/Logs/Test*/*.xcresult")

        if verbose {
            print("list (count: \(xcresultFiles.count)):")
            xcresultFiles.forEach { print("\t\($0.pathString)") }
        }

        guard let xcresultFile = xcresultFiles.first else {
            throw CodeCoverageError.notFoundXCTest
        }

        if verbose {
            print("\nselect: \(xcresultFile.pathString)")
        }

        let coverageLinesValue = try await CodeCoverageXcode(
            currentDirectory: currentDirectory,
            xcresultFile: xcresultFile,
            commandRunnerService: commandRunnerService(verbose: verbose),
            ignoreFilenameRegex: ignoreFilenameRegex
        )
        .run()

        let codeCoverageOutputFormat = CodeCoverageOutputFormatDefault(outputFormat: outputFormat)
        codeCoverageOutputFormat.format(coverageLinesValue)
    }
}

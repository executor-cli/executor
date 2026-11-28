import ExecutorCore
import Path
@testable import XcodeBuild

final class XcodeBuildDocumentationServiceMock: XcodeBuildDocumentationService, @unchecked Sendable {
    // MARK: - runXcodeBuild

    var runXcodeBuildThrowableError: Error?
    var runXcodeBuildCallsCount = 0
    var runXcodeBuildReceivedArguments: (parameters: XcodeBuildParameters, verbose: Bool)?

    func runXcodeBuild(
        parameters: XcodeBuildParameters,
        verbose: Bool
    ) throws {
        if let error = runXcodeBuildThrowableError {
            throw error
        }
        runXcodeBuildCallsCount += 1
        runXcodeBuildReceivedArguments = (parameters, verbose)
    }

    // MARK: - generateDocumentations (multiple archives)

    var generateDocumentationsMultipleThrowableError: Error?
    var generateDocumentationsMultipleCallsCount = 0
    var generateDocumentationsMultipleReceivedArguments: (
        doccPath: String,
        doccArchives: [AbsolutePath],
        documentationParameters: XcodeBuildDocumentationParameters,
        derivedData: AbsolutePath?,
        verbose: Bool
    )?

    func generateDocumentations(
        _ doccPath: String,
        doccArchives: [AbsolutePath],
        documentationParameters: XcodeBuildDocumentationParameters,
        derivedData: AbsolutePath?,
        verbose: Bool
    ) throws {
        if let error = generateDocumentationsMultipleThrowableError {
            throw error
        }
        generateDocumentationsMultipleCallsCount += 1
        generateDocumentationsMultipleReceivedArguments = (
            doccPath, doccArchives, documentationParameters, derivedData, verbose
        )
    }

    // MARK: - generateDocumentations (single archive)

    var generateDocumentationsSingleThrowableError: Error?
    var generateDocumentationsSingleCallsCount = 0
    var generateDocumentationsSingleReceivedArguments: (
        doccPath: String,
        doccarchive: AbsolutePath,
        documentationParameters: XcodeBuildDocumentationParameters,
        derivedData: AbsolutePath?,
        verbose: Bool
    )?

    func generateDocumentations(
        _ doccPath: String,
        doccarchive: AbsolutePath,
        documentationParameters: XcodeBuildDocumentationParameters,
        derivedData: AbsolutePath?,
        verbose: Bool
    ) throws {
        if let error = generateDocumentationsSingleThrowableError {
            throw error
        }
        generateDocumentationsSingleCallsCount += 1
        generateDocumentationsSingleReceivedArguments = (
            doccPath, doccarchive, documentationParameters, derivedData, verbose
        )
    }

    // MARK: - generateDocumentation

    var generateDocumentationThrowableError: Error?
    var generateDocumentationCallsCount = 0
    var generateDocumentationReceivedArguments: (
        doccPath: String,
        doccarchive: AbsolutePath,
        documentationParameters: XcodeBuildDocumentationParameters,
        derivedData: AbsolutePath?,
        verbose: Bool
    )?

    func generateDocumentation(
        _ doccPath: String,
        doccarchive: AbsolutePath,
        documentationParameters: XcodeBuildDocumentationParameters,
        derivedData: AbsolutePath?,
        verbose: Bool
    ) throws {
        if let error = generateDocumentationThrowableError {
            throw error
        }
        generateDocumentationCallsCount += 1
        generateDocumentationReceivedArguments = (
            doccPath, doccarchive, documentationParameters, derivedData, verbose
        )
    }
}

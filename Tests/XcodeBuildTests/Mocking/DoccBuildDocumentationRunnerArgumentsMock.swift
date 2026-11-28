import DestinationDevices
import ExecutorCore
import Path
@testable import XcodeBuild

final class DoccBuildDocumentationRunnerArgumentsMock: DoccBuildDocumentationRunnerArguments {
    // MARK: - buildForMultiDocumentation

    var buildForMultiDocumentationWithDoccArchivesDocumentationParametersDerivedDataThrowableError: Error?
    var buildForMultiDocumentationWithDoccArchivesDocumentationParametersDerivedDataCallsCount = 0
    var buildForMultiDocumentationWithDoccArchivesDocumentationParametersDerivedDataCalled: Bool {
        buildForMultiDocumentationWithDoccArchivesDocumentationParametersDerivedDataCallsCount > 0
    }

    var buildForMultiDocumentationWithDoccArchivesDocumentationParametersDerivedDataReceivedArguments: (
        doccarchive: Path.AbsolutePath,
        documentationParameters: XcodeBuildDocumentationParameters,
        derivedData: AbsolutePath?
    )?
    var buildForMultiDocumentationWithDoccArchivesDocumentationParametersDerivedDataReceivedInvocations: [(
        doccarchive: Path.AbsolutePath,
        documentationParameters: XcodeBuildDocumentationParameters,
        derivedData: AbsolutePath?
    )] = []
    var buildForMultiDocumentationWithDoccArchivesDocumentationParametersDerivedDataReturnValue: [String]!
    var buildForMultiDocumentationWithDoccArchivesDocumentationParametersDerivedDataClosure: ((
        Path.AbsolutePath,
        XcodeBuildDocumentationParameters,
        AbsolutePath?
    ) throws -> [String])?

    func buildForMultiDocumentation(
        withDoccArchives doccarchive: Path.AbsolutePath,
        documentationParameters: XcodeBuildDocumentationParameters,
        derivedData: AbsolutePath?
    ) throws -> [String] {
        if let error =
            buildForMultiDocumentationWithDoccArchivesDocumentationParametersDerivedDataThrowableError {
            throw error
        }
        buildForMultiDocumentationWithDoccArchivesDocumentationParametersDerivedDataCallsCount += 1
        buildForMultiDocumentationWithDoccArchivesDocumentationParametersDerivedDataReceivedArguments = (
            doccarchive: doccarchive,
            documentationParameters: documentationParameters,
            derivedData: derivedData
        )
        buildForMultiDocumentationWithDoccArchivesDocumentationParametersDerivedDataReceivedInvocations
            .append((
                doccarchive: doccarchive,
                documentationParameters: documentationParameters,
                derivedData: derivedData
            ))
        return try buildForMultiDocumentationWithDoccArchivesDocumentationParametersDerivedDataClosure
            .map { try $0(
                doccarchive,
                documentationParameters,
                derivedData
            ) } ?? buildForMultiDocumentationWithDoccArchivesDocumentationParametersDerivedDataReturnValue
    }

    // MARK: - buildForSingleDocumentation

    var buildForSingleDocumentationWithDoccArchivesDocumentationParametersDerivedDataThrowableError: Error?
    var buildForSingleDocumentationWithDoccArchivesDocumentationParametersDerivedDataCallsCount = 0
    var buildForSingleDocumentationWithDoccArchivesDocumentationParametersDerivedDataCalled: Bool {
        buildForSingleDocumentationWithDoccArchivesDocumentationParametersDerivedDataCallsCount > 0
    }

    var buildForSingleDocumentationWithDoccArchivesDocumentationParametersDerivedDataReceivedArguments: (
        doccarchive: Path.AbsolutePath,
        documentationParameters: XcodeBuildDocumentationParameters,
        derivedData: AbsolutePath?
    )?
    var buildForSingleDocumentationWithDoccArchivesDocumentationParametersDerivedDataReceivedInvocations: [(
        doccarchive: Path.AbsolutePath,
        documentationParameters: XcodeBuildDocumentationParameters,
        derivedData: AbsolutePath?
    )] = []
    var buildForSingleDocumentationWithDoccArchivesDocumentationParametersDerivedDataReturnValue: [String]!
    var buildForSingleDocumentationWithDoccArchivesDocumentationParametersDerivedDataClosure: ((
        Path.AbsolutePath,
        XcodeBuildDocumentationParameters,
        AbsolutePath?
    ) throws -> [String])?

    func buildForSingleDocumentation(
        withDoccArchives doccarchive: Path.AbsolutePath,
        documentationParameters: XcodeBuildDocumentationParameters,
        derivedData: AbsolutePath?
    ) throws -> [String] {
        if let error =
            buildForSingleDocumentationWithDoccArchivesDocumentationParametersDerivedDataThrowableError {
            throw error
        }
        buildForSingleDocumentationWithDoccArchivesDocumentationParametersDerivedDataCallsCount += 1
        buildForSingleDocumentationWithDoccArchivesDocumentationParametersDerivedDataReceivedArguments = (
            doccarchive: doccarchive,
            documentationParameters: documentationParameters,
            derivedData: derivedData
        )
        buildForSingleDocumentationWithDoccArchivesDocumentationParametersDerivedDataReceivedInvocations
            .append((
                doccarchive: doccarchive,
                documentationParameters: documentationParameters,
                derivedData: derivedData
            ))
        return try buildForSingleDocumentationWithDoccArchivesDocumentationParametersDerivedDataClosure
            .map { try $0(
                doccarchive,
                documentationParameters,
                derivedData
            ) } ?? buildForSingleDocumentationWithDoccArchivesDocumentationParametersDerivedDataReturnValue
    }
}

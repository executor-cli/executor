import ArchiveKit
import ExecutorCore
import LoggingKitWrapper
import XcodeBuild

struct DeployServiceNotarize: XcodeDeployment {
    let component = "notarize-xcode"
    let deployOperation: any NotaryToolOperation
    let staplerOperation: any StaplerOperation
    let zipArchiveService: any ArchiveService
    let appleAPITokenOperation: any AppleAPITokenOperation
    let archiveServices: any XcodeBuildServices
    let exportArchiveServices: any XcodeBuildServices
    let version: any AgvToolOperation
    var sentryOperation: (any SentryOperation)?
    var logger: (any LoggerWrapper)?
    let verbose: Bool

    func performDeployment(options: DeployServiceParameters, log: DeploymentLog?) async throws {
        try await archiveAndExport(options, log: log)
        let auth = try loadCredentials(appleAPITokenOperation, log: log)
        let file = try exportedFile(options, recursive: true, log: log)
        let submission = try await prepareSubmission(file, log: log)
        try await deployOperation.submitAndCheckAcceptance(submission, auth: auth, log: log)
        try await staple(file, log: log)
        try await packageRelease(file, options: options, log: log)
        try await publishToSentry(options, log: log)
    }

    private func prepareSubmission(_ file: AbsolutePath, log: DeploymentLog?) async throws -> AbsolutePath {
        if file.extension == "pkg" {
            return file
        }
        let name = file.basenameWithoutExt + ".zip"
        log?.start("creating notarization ZIP for \(file)")
        try await zipArchiveService.archive(file, into: file.parentDirectory, named: name)
        log?.finish()
        return file.parentDirectory.appending(component: name)
    }

    private func staple(_ file: AbsolutePath, log: DeploymentLog?) async throws {
        log?.start("stapling notarization ticket to \(file)")
        try await staplerOperation.staple(exportFile: file, verbose: verbose)
        log?.finish()
    }

    private func packageRelease(
        _ file: AbsolutePath, options: DeployServiceParameters, log: DeploymentLog?
    ) async throws {
        let name = "\(file.basenameWithoutExt)-\(options.tag)-(\(options.buildNumber)).zip"
        log?.start("packaging stapled release \(name)")
        try await zipArchiveService.archive(file, into: .currentWorkingDirectory, named: name)
        log?.finish()
        log?.info("Created \(name) in the working directory")
    }
}

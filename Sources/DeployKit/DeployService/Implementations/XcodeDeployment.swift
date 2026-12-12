import DestinationDevices
import ExecutorCore
import Foundation
import XcodeBuild

protocol XcodeDeployment: DeploymentWorkflow {
    var version: any AgvToolOperation { get }
    var archiveServices: any XcodeBuildServices { get }
    var exportArchiveServices: any XcodeBuildServices { get }
    var sentryOperation: (any SentryOperation)? { get }
    var appleAPITokenOperation: any AppleAPITokenOperation { get }
    var verbose: Bool { get }
}

extension XcodeDeployment {
    var credentials: (any AppleAPITokenOperation)? {
        appleAPITokenOperation
    }

    func archiveAndExport(_ options: DeployServiceParameters, log: DeploymentLog?) async throws {
        try await updateVersions(options, log: log)
        let parameters = XcodeBuildParameters.default(
            scheme: options.scheme,
            platforms: [options.platform],
            archivePath: options.archivePath,
            exportArchivePath: options.exportArchivePath,
            exportOptionsPlist: options.exportOptionsPlist,
            enableClining: options.enableClining
        )
        try await archive(parameters, destination: options.archivePath, log: log)
        try await export(parameters, destination: options.exportArchivePath, log: log)
    }

    private func updateVersions(_ options: DeployServiceParameters, log: DeploymentLog?) async throws {
        log?.start("setting build number \(options.buildNumber)")
        try await version.setNewVersion(options.buildNumber)
        log?.finish()
        log?.start("setting marketing version \(options.tag)")
        try await version.setNewMarketingVersion(options.tag)
        log?.finish()
    }

    private func archive(
        _ parameters: XcodeBuildParameters, destination: AbsolutePath, log: DeploymentLog?
    ) async throws {
        log?.start("xcodebuild archive to \(destination)")
        try await archiveServices.build(forType: .archive, parameters: parameters, verbose: verbose)
        log?.finish()
    }

    private func export(
        _ parameters: XcodeBuildParameters, destination: AbsolutePath, log: DeploymentLog?
    ) async throws {
        log?.start("xcodebuild export to \(destination)")
        try await exportArchiveServices.build(
            forType: .exportArchive,
            parameters: parameters,
            verbose: verbose
        )
        log?.finish()
    }

    func exportedFile(
        _ options: DeployServiceParameters,
        recursive: Bool,
        log: DeploymentLog?
    ) throws -> AbsolutePath {
        log?.start("finding exported \(options.platform.rawValue) artifact in \(options.exportArchivePath)")
        let files = options.platform.extensionName.flatMap {
            options.exportArchivePath.glob(pattern: (recursive ? "**/*." : "*.") + $0)
        }
        guard let file = files.first else {
            throw DeployServiceError.notFoundUploadFile(for: options.platform)
        }

        log?.info("Selected \(file) from \(files.count) export candidate(s)")
        log?.finish()
        return file
    }

    func publishToSentry(_ options: DeployServiceParameters, log: DeploymentLog?) async throws {
        guard let project = options.sentryProjectId?.trimmingCharacters(in: .whitespacesAndNewlines),
              !project.isEmpty, let sentryOperation else { return }

        log?.protect(sentryOperation.authToken)
        log?.start("Sentry release creation for \(project)")
        try await sentryOperation.newReleaseOnSentry(
            projectID: project,
            buildNumber: options.buildNumber,
            marketingVersion: options.tag,
            isFinalized: false
        )
        log?.finish()
        let name = options.scheme + "_" + options.platform.rawValue + ".xcarchive"
        let archive = options.archivePath.appending(component: name)
        log?.start("Sentry dSYM upload from \(archive)")
        try await sentryOperation.uploadDSYMsOnSentry(projectID: project, archivePath: archive, dryRun: false)
        log?.finish()
    }
}

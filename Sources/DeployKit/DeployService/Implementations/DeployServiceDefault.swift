import DestinationDevices
import ExecutorCore
import Foundation
import XcodeBuild

struct DeployServiceDefault: DeployService, Sendable {
    let deployOperation: any ITuneTransporter
    let appleAPITokenOperation: any AppleAPITokenOperation
    let archiveServices: any XcodeBuildServices
    let exportArchiveServices: any XcodeBuildServices
    let version: any AgvToolOperation
    let sentryOperation: (any SentryOperation)?
    let verbose: Bool

    func deploy(
        options: DeployServiceParameters
    ) async throws {
        do {
            try await performDeployment(options: options)
        } catch {
            let deploymentError = error
            do {
                try appleAPITokenOperation.unloadFastlaneAPIToken()
            } catch {
                let message = "Deployment credential cleanup failed: \(error.localizedDescription)\n"
                FileHandle.standardError.write(Data(message.utf8))
            }
            throw deploymentError
        }
        try appleAPITokenOperation.unloadFastlaneAPIToken()
    }

    private func performDeployment(options: DeployServiceParameters) async throws {
        try await version
            .setNewVersion(options.buildNumber)

        try await version
            .setNewMarketingVersion(options.tag)

        let parameters = XcodeBuildParameters
            .default(
                scheme: options.scheme,
                platforms: [options.platform],
                archivePath: options.archivePath,
                exportArchivePath: options.exportArchivePath,
                exportOptionsPlist: options.exportOptionsPlist,
                enableClining: options.enableClining
            )

        try await archiveServices.build(
            forType: .archive,
            parameters: parameters,
            verbose: verbose
        )

        try await exportArchiveServices.build(
            forType: .exportArchive,
            parameters: parameters,
            verbose: verbose
        )

        let appleAPIToken = try appleAPITokenOperation
            .loadFastlaneAPIToken()

        if verbose {
            print("archivePath:", options.archivePath)
            print("exportArchivePath:", options.exportArchivePath)
        }

        let files = options.platform.extensionName
            .flatMap { options.exportArchivePath
                .glob(pattern: "*.\($0)")
            }

        print("--- [ Potential upload files log start] ----")
        print(files)
        print("--- [ Potential upload files log end] ----")

        guard let file = files
            .first else {
            throw DeployServiceError.notFoundUploadFile(for: options.platform)
        }

        let auth = XcodeAuth(
            issuerID: appleAPIToken.issuerID,
            privateKeyID: appleAPIToken.keyID,
            privateKey: appleAPIToken.key.privateKeyContent(),
            appleAPITokenDirectory: appleAPITokenOperation.directory
        )

        try await deployOperation
            .altoolValidateApp(
                file: file,
                platform: options.platform,
                auth: auth,
                buildNumber: options.buildNumber,
                marketingVersion: options.tag
            )

        try await deployOperation
            .altoolUploadApp(
                file: file,
                platform: options.platform,
                auth: auth
            )

        if let sentryProjectId = options.sentryProjectId, let sentryOperation {
            try await sentryOperation.newReleaseOnSentry(
                projectID: sentryProjectId,
                buildNumber: options.buildNumber,
                marketingVersion: options.tag,
                isFinalized: false
            )
            let archiveName = archiveFolderName(using: options.scheme, destination: options.platform)
            let archivePath = options.archivePath.appending(component: archiveName)
            try await sentryOperation.uploadDSYMsOnSentry(
                projectID: sentryProjectId,
                archivePath: archivePath,
                dryRun: false
            )
        }
    }

    private func archiveFolderName(using name: String, destination: Platform) -> String {
        name + "_" + destination.rawValue + ".xcarchive"
    }
}

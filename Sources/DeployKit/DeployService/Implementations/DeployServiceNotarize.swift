import ArchiveKit
import DestinationDevices
@preconcurrency import ExecutorCore
import Foundation
import XcodeBuild

struct DeployServiceNotarize: DeployService, Sendable {
    let deployOperation: any NotaryToolOperation
    let staplerOperation: any StaplerOperation
    let zipArchiveService: any ArchiveService
    let appleAPITokenOperation: any AppleAPITokenOperation
    let archiveServices: any XcodeBuildServices
    let exportArchiveServices: any XcodeBuildServices
    let version: any AgvToolOperation
    let sentryOperation: (any SentryOperation)?
    let fileManager: FileManager
    let verbose: Bool

    init(
        deployOperation: any NotaryToolOperation,
        staplerOperation: any StaplerOperation,
        zipArchiveService: any ArchiveService,
        appleAPITokenOperation: any AppleAPITokenOperation,
        archiveServices: any XcodeBuildServices,
        exportArchiveServices: any XcodeBuildServices,
        version: any AgvToolOperation,
        sentryOperation: (any SentryOperation)?,
        fileManager: FileManager = .default,
        verbose: Bool
    ) {
        self.deployOperation = deployOperation
        self.staplerOperation = staplerOperation
        self.zipArchiveService = zipArchiveService
        self.appleAPITokenOperation = appleAPITokenOperation
        self.archiveServices = archiveServices
        self.exportArchiveServices = exportArchiveServices
        self.sentryOperation = sentryOperation
        self.version = version
        self.fileManager = fileManager
        self.verbose = verbose
    }

    func deploy(
        options: DeployServiceParameters
    ) async throws {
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

        defer {
            try? appleAPITokenOperation.unloadFastlaneAPIToken()
            try? appleAPITokenOperation.deleteFastlaneAPITokenFile()
        }

        let appleAPIToken = try appleAPITokenOperation
            .loadFastlaneAPIToken()

        if verbose {
            print("archivePath:", options.archivePath)
            print("exportArchivePath:", options.exportArchivePath)
        }

        guard let file = options.platform.extensionName
            .flatMap({ options.exportArchivePath.glob(pattern: "**/*.\($0)") }).first else {
            throw DeployServiceError.notFoundUploadFile(for: options.platform)
        }

        if verbose {
            print("choose file:", file.pathString)
        }

        let zipFile = file.parentDirectory
            .appending(
                component: file.basenameWithoutExt.appending(".zip")
            )

        try await zipArchiveService.archive(
            file,
            into: file.parentDirectory,
            named: zipFile.basename
        )

        let auth = XcodeAuth(
            issuerID: appleAPIToken.issuerID,
            privateKeyID: appleAPIToken.keyID,
            privateKey: appleAPIToken.key.privateKeyContent(),
            appleAPITokenDirectory: appleAPITokenOperation.directory
        )

        if verbose {
            print("zip file to upload:", file.pathString)
        }

        let uploadResult = try await deployOperation
            .submit(
                exportFile: zipFile,
                xcodeAuth: auth,
                force: false
            )
        if verbose {
            print("id:", uploadResult.id)
            print("message:", uploadResult.message)
            print("status:", uploadResult.status)
        }

        guard uploadResult.status != "Invalid" else {
            throw DeployServiceError.invalidNotarization(
                id: uploadResult.id,
                message: uploadResult.message,
                status: uploadResult.status
            )
        }

        if uploadResult.status == "Accepted" {
            print("🎉 The build was accepted for notarization. Please wait a few minutes for the result.")
        }

        if verbose {
            print("zip file uploaded:", zipFile.pathString)
        }

        try await staplerOperation.staple(
            exportFile: file,
            verbose: verbose
        )

        // Create a new zip file from the notarized app

        let named = zipFile.basenameWithoutExt + "-" + options.tag + "-" + "(\(options.buildNumber))" + ".zip"

        try await zipArchiveService.archive(
            file,
            into: .currentWorkingDirectory,
            named: named
        )

        print("🎉 moved notarized app \(named) to current working directory")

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

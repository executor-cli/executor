import ArchiveKit
@preconcurrency import ExecutorCore
import Foundation
import LoggingKitWrapper
import SecurityKit
import SwiftPackage

struct DeployServiceNotarizeSPMZip: SwiftPackageDeployment {
    let component = "package-zip"
    let logger: (any LoggerWrapper)?
    var credentials: (any AppleAPITokenOperation)? {
        nil
    }

    let swiftBuildService: any SwiftBuildService
    let lipoService: any LipoService
    let securityFindIdentityUseCase: any SecurityFindIdentityUseCase
    let fileManager: FileManagerProtocol
    let currentDirectory: AbsolutePath
    let verbose: Bool
    private let defaultBundleID: String
    let codesignServices: any CodesignServices
    private let archiveService: any ArchiveService
    let printer: any Printer
    let archs: Set<SwiftBuildArch>

    init(
        archs: Set<SwiftBuildArch>,
        swiftBuildService: any SwiftBuildService,
        lipoService: any LipoService,
        securityFindIdentityUseCase: any SecurityFindIdentityUseCase,
        codesignServices: any CodesignServices,
        archiveService: any ArchiveService,
        printer: any Printer,
        defaultBundleID: String,
        currentDirectory: AbsolutePath = .currentWorkingDirectory,
        fileManager: FileManagerProtocol = FileManager.default,
        logger: (any LoggerWrapper)? = nil,
        verbose: Bool
    ) {
        self.logger = logger
        self.archs = archs
        self.swiftBuildService = swiftBuildService
        self.lipoService = lipoService
        self.securityFindIdentityUseCase = securityFindIdentityUseCase
        self.defaultBundleID = defaultBundleID
        self.currentDirectory = currentDirectory
        self.codesignServices = codesignServices
        self.archiveService = archiveService
        self.printer = printer
        self.fileManager = fileManager
        self.verbose = verbose
    }

    func performDeployment(
        options: DeployServiceParameters,
        log: DeploymentLog?
    ) async throws {
        let exportPath = options.exportArchivePath
        let executorPath = try await signedExecutable(options, log: log)
        let pkgroot = exportPath.appending(component: "pkgroot")

        try await createContainerFolder(
            log: log,
            scheme: options.scheme,
            executablePath: executorPath,
            pkgrootContainer: pkgroot,
            verbose: verbose
        )

        let destinationPath = exportPath
            .appending(component: "\(options.scheme).zip")

        try await zipSources(
            log: log,
            pkgroot: pkgroot,
            destination: destinationPath,
            verbose: verbose
        )
    }

    private func zipSources(
        log: DeploymentLog?,
        pkgroot: AbsolutePath,
        destination: AbsolutePath,
        verbose: Bool
    ) async throws {
        log?.start("creating ZIP \(destination)")
        try await archiveService.archive(
            pkgroot,
            into: destination.parentDirectory,
            named: destination.basename
        )
        log?.finish()
    }
}

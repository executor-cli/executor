import ArchiveKit
import DestinationDevices
import ExecutorCore
import Foundation
import LoggingKitWrapper
import SecurityKit
import SwiftPackage
import XcodeBuild

/// Deprecated alias for `DeployKitFactory` — use `DeployKitFactory` directly.
@available(*, deprecated, renamed: "DeployKitFactory", message: "Use DeployKitFactory instead.")
public typealias DeployServiceFactory = DeployKitFactory

/// Factory for constructing deployment service graphs (build parameters, notarization, upload).
public enum DeployKitFactory: Sendable {
    public static func buildParameters(
        buildNumber: String,
        tag: String,
        scheme: String,
        platform: Platform = .iOS,
        archivePath: AbsolutePath? = nil,
        exportArchivePath: AbsolutePath? = nil,
        exportOptionsPlist: AbsolutePath?,
        sentryProjectId: String? = nil,
        enableClining: Bool = false
    ) throws -> DeployServiceParameters {
        guard let exportOptionsPlist else {
            throw DeployServiceError.notFoundExportOptionsPlist
        }

        // Create a folder by scheme_platform to separate the build
        let folder = scheme + "_" + platform.rawValue

        let archiveRoot = archivePath ?? .archivePath
        let exportRoot = exportArchivePath ?? .exportArchivePath

        return DeployServiceParameters(
            buildNumber: buildNumber,
            tag: tag,
            scheme: scheme,
            platform: platform,
            archivePath: archiveRoot.appending(component: folder),
            exportArchivePath: exportRoot.appending(component: folder),
            exportOptionsPlist: exportOptionsPlist,
            sentryProjectId: sentryProjectId,
            enableClining: enableClining
        )
    }

    public static func buildParametersSPM(
        buildNumber: String,
        tag: String,
        scheme: String,
        exportArchivePath: AbsolutePath? = nil,
        enableClining: Bool = false,
        bundleID: String? = nil
    ) throws -> DeployServiceParameters {
        // Create a folder to export cli's
        let folder = "exports"

        // Don't use it inside spm
        let archiveRoot = AbsolutePath.archivePath
        let exportRoot = exportArchivePath ?? .exportArchivePath

        return DeployServiceParameters(
            buildNumber: buildNumber,
            tag: tag,
            scheme: scheme,
            platform: .macOS,
            archivePath: archiveRoot.appending(component: folder),
            exportArchivePath: exportRoot.appending(component: folder),
            exportOptionsPlist: nil,
            sentryProjectId: nil,
            enableClining: enableClining
        )
    }

    public static func makeDeploy(
        deployOperation: any AppTransporter,
        validator: (any AppValidator)? = nil,
        appleAPITokenOperation: any AppleAPITokenOperation,
        archiveServices: any XcodeBuildServices,
        exportArchiveServices: any XcodeBuildServices,
        version: any AgvToolOperation,
        sentryOperation: (any SentryOperation)? = nil,
        logger: (any LoggerWrapper)? = nil,
        verbose: Bool = false
    ) -> any DeployService {
        DeployServiceDefault(
            validator: validator,
            deployOperation: deployOperation,
            appleAPITokenOperation: appleAPITokenOperation,
            archiveServices: archiveServices,
            exportArchiveServices: exportArchiveServices,
            version: version,
            sentryOperation: sentryOperation,
            logger: logger,
            verbose: verbose
        )
    }

    public static func makeNotarize(
        deployOperation: any NotaryToolOperation,
        staplerOperation: any StaplerOperation,
        zipArchiveService: any ArchiveService,
        appleAPITokenOperation: any AppleAPITokenOperation,
        archiveServices: any XcodeBuildServices,
        exportArchiveServices: any XcodeBuildServices,
        version: any AgvToolOperation,
        sentryOperation: (any SentryOperation)? = nil,
        logger: (any LoggerWrapper)? = nil,
        verbose: Bool = false
    ) -> any DeployService {
        DeployServiceNotarize(
            deployOperation: deployOperation,
            staplerOperation: staplerOperation,
            zipArchiveService: zipArchiveService,
            appleAPITokenOperation: appleAPITokenOperation,
            archiveServices: archiveServices,
            exportArchiveServices: exportArchiveServices,
            version: version,
            sentryOperation: sentryOperation,
            logger: logger,
            verbose: verbose
        )
    }

    public static func makeNotarizeSPM(
        type: DeployCLIType,
        archs: Set<SwiftBuildArch> = Set(SwiftBuildArch.allCases),
        swiftBuildService: any SwiftBuildService,
        notaryToolOperation: any NotaryToolOperation,
        appleAPITokenOperation: any AppleAPITokenOperation,
        lipoService: any LipoService,
        securityFindIdentityUseCase: any SecurityFindIdentityUseCase,
        codesignServices: any CodesignServices,
        pkgServices: any PkgServices,
        archiveService: any ArchiveService,
        staplerOperation: any StaplerOperation,
        defaultBundleID: String,
        currentDirectory: AbsolutePath = .currentWorkingDirectory,
        fileManager: FileManagerProtocol = FileManager.default,
        printer: Printer = PrinterFactory.create(),
        logger: (any LoggerWrapper)? = nil,
        verbose: Bool = false
    ) -> any DeployService {
        switch type {
        case .pkg:
            DeployServiceNotarizeSPM(
                archs: archs,
                swiftBuildService: swiftBuildService,
                notaryToolOperation: notaryToolOperation,
                appleAPITokenOperation: appleAPITokenOperation,
                lipoService: lipoService,
                securityFindIdentityUseCase: securityFindIdentityUseCase,
                codesignServices: codesignServices,
                pkgServices: pkgServices,
                staplerOperation: staplerOperation,
                printer: printer,
                defaultBundleID: defaultBundleID,
                currentDirectory: currentDirectory,
                fileManager: fileManager,
                logger: logger,
                verbose: verbose
            )
        case .zip:
            DeployServiceNotarizeSPMZip(
                archs: archs,
                swiftBuildService: swiftBuildService,
                lipoService: lipoService,
                securityFindIdentityUseCase: securityFindIdentityUseCase,
                codesignServices: codesignServices,
                archiveService: archiveService,
                printer: printer,
                defaultBundleID: defaultBundleID,
                currentDirectory: currentDirectory,
                fileManager: fileManager,
                logger: logger,
                verbose: verbose
            )
        }
    }

    public static func makePkgServices() -> any PkgServices {
        PkgServicesDefault()
    }
}

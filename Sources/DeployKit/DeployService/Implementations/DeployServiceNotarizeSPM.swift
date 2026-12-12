import ArchiveKit
@preconcurrency import ExecutorCore
import Foundation
import LoggingKitWrapper
import SecurityKit
import SwiftPackage

struct DeployServiceNotarizeSPM: SwiftPackageDeployment {
    let component = "notarize-pkg"
    let logger: (any LoggerWrapper)?
    var credentials: (any AppleAPITokenOperation)? {
        appleAPITokenOperation
    }

    let swiftBuildService: any SwiftBuildService
    private let notaryToolOperation: any NotaryToolOperation
    private let appleAPITokenOperation: any AppleAPITokenOperation
    let lipoService: any LipoService
    let securityFindIdentityUseCase: any SecurityFindIdentityUseCase
    let fileManager: FileManagerProtocol
    let currentDirectory: AbsolutePath
    let verbose: Bool
    private let defaultBundleID: String
    let codesignServices: any CodesignServices
    private let pkgServices: any PkgServices
    private let staplerOperation: any StaplerOperation
    let printer: any Printer
    let archs: Set<SwiftBuildArch>

    init(
        archs: Set<SwiftBuildArch>,
        swiftBuildService: any SwiftBuildService,
        notaryToolOperation: any NotaryToolOperation,
        appleAPITokenOperation: any AppleAPITokenOperation,
        lipoService: any LipoService,
        securityFindIdentityUseCase: any SecurityFindIdentityUseCase,
        codesignServices: any CodesignServices,
        pkgServices: any PkgServices,
        staplerOperation: any StaplerOperation,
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
        self.notaryToolOperation = notaryToolOperation
        self.appleAPITokenOperation = appleAPITokenOperation
        self.lipoService = lipoService
        self.securityFindIdentityUseCase = securityFindIdentityUseCase
        self.defaultBundleID = defaultBundleID
        self.currentDirectory = currentDirectory
        self.codesignServices = codesignServices
        self.pkgServices = pkgServices
        self.printer = printer
        self.staplerOperation = staplerOperation
        self.fileManager = fileManager
        self.verbose = verbose
    }

    func performDeployment(
        options: DeployServiceParameters,
        log: DeploymentLog?
    ) async throws {
        let exportPath = options.exportArchivePath
        let executorPath = try await signedExecutable(options, log: log)
        let installer = try await installerIdentity(log)
        let pkg = exportPath.appending(component: "\(options.scheme).pkg")
        let root = exportPath.appending(component: "pkgroot")
        try await createContainerFolder(
            log: log,
            scheme: options.scheme,
            executablePath: executorPath,
            pkgrootContainer: root,
            verbose: verbose
        )
        let component = try await buildComponent(options, root: root, log: log)
        try await signInstaller(options, identity: installer, component: component, pkg: pkg, log: log)
        try removeComponent(component, log: log)
        try await notarizeAndVerify(pkgPath: pkg, log: log)
    }

    private func installerIdentity(_ log: DeploymentLog?) async throws -> String {
        log?.start("Developer ID Installer lookup")
        let identity = try await securityFindIdentityUseCase.getDeveloperIDInstaller()
        log?.finish()
        return identity
    }

    private func removeComponent(_ file: AbsolutePath, log: DeploymentLog?) throws {
        guard fileManager.fileExists(atPath: file.pathString) else { return }

        log?.start("removing temporary package \(file)")
        try fileManager.removeItem(at: file.path)
        log?.finish()
    }

    private func buildComponent(
        _ options: DeployServiceParameters, root: AbsolutePath, log: DeploymentLog?
    ) async throws -> AbsolutePath {
        let pkg = options.exportArchivePath.appending(component: "\(options.scheme)-temporary.pkg")
        let bundleID = defaultBundleID + "." + options.scheme
        log?.start("pkgbuild \(pkg)")
        try await pkgServices.pkgbuild(
            parameters: [
                "--root", root.pathString, "--identifier", bundleID, "--version",
                options.tag, "--install-location", "/usr/local/bin/", pkg.pathString
            ],
            verbose: verbose
        )
        log?.finish()
        return pkg
    }

    private func signInstaller(
        _ options: DeployServiceParameters,
        identity: String,
        component: AbsolutePath,
        pkg: AbsolutePath,
        log: DeploymentLog?
    ) async throws {
        let bundleID = defaultBundleID + "." + options.scheme
        log?.start("productbuild \(pkg)")
        try await pkgServices.productBuild(
            parameters: [
                "--package", component.pathString, "--identifier", bundleID, "--version",
                options.tag, "--sign", identity, pkg.pathString
            ],
            verbose: verbose
        )
        log?.finish()
    }

    private func notarizeAndVerify(
        pkgPath: AbsolutePath,
        log: DeploymentLog?
    ) async throws {
        let auth = try loadCredentials(appleAPITokenOperation, log: log)
        try await notaryToolOperation.submitAndCheckAcceptance(pkgPath, auth: auth, log: log)
        log?.start("stapling notarization ticket to \(pkgPath)")
        try await staplerOperation.staple(exportFile: pkgPath, verbose: verbose)
        log?.finish()
        log?.start("Gatekeeper assessment of \(pkgPath)")
        try await pkgServices.spctl(exportFile: pkgPath, verbose: verbose)
        log?.finish()
    }
}

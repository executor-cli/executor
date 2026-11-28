import ArchiveKit
import DestinationDevices
@preconcurrency import ExecutorCore
import Foundation
import SecurityKit
import SwiftPackage
import XcodeBuild

/// // build
/// // "swift build --configuration release --arch arm64 --arch x86_64"
/// // "lipo -info .build/apple/Products/Release/prf"
///
/// // sign
/// // security find-identity -p basic -v
/// // codesign --sign "Developer ID Application: Your Name (ABCDEFGHJK)" --options runtime  --timestamp
/// .build/apple/Products/Release/prf
/// // codesign --display --verbose .build/apple/Products/Release/prf
/// // mkdir .build/pkgroot
/// // cp .build/apple/Products/Release/prf .build/pkgroot/
///
/// // pkgbuild --root .build/pkgroot --identifier com.scriptingosx.prf --version 1.0 --install-location
/// // /usr/local/bin/ prf.pkg
/// // productbuild --package prf.pkg --identifier com.scriptingosx.prf --version 1.0 --sign "Developer ID
/// // Installer: Your Name (ABCDEFGHJK)" prf-1.0.pkg
/// // rm prf.pkg
///
/// // notorize
/// // xcrun notarytool submit prf-1.0.pkg --keychain-profile notary-example.com --wait
/// // xcrun notarytool log <submission-uuid> --keychain-profile notary-example.com
/// // xcrun stapler staple prf-1.0.pkg
/// // spctl --assess --verbose -t install prf-1.0.pkg
///
/// https://scriptingosx.com/2023/08/build-a-notarized-package-with-a-swift-package-manager-executable/
/// https://scriptingosx.com/2021/07/notarize-a-command-line-tool-with-notarytool/
struct DeployServiceNotarizeSPM: DeployService, Sendable {
    private let swiftBuildService: any SwiftBuildService
    private let notaryToolOperation: any NotaryToolOperation
    private let appleAPITokenOperation: any AppleAPITokenOperation
    private let lipoService: any LipoService
    private let securityFindIdentityUseCase: any SecurityFindIdentityUseCase
    private let fileManager: FileManagerProtocol
    private let currentDirectory: AbsolutePath
    private let verbose: Bool
    private let defaultBundleID: String
    private let codesignServices: any CodesignServices
    private let pkgServices: any PkgServices
    private let staplerOperation: any StaplerOperation
    private let printer: any Printer
    private let archs: Set<SwiftBuildArch>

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
        verbose: Bool
    ) {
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

    func deploy(
        options: DeployServiceParameters
    ) async throws {
        let exportPath = options.exportArchivePath

        if verbose {
            printer.print("Starting to notarize the app...")
            printer.print("app: \(options.scheme) for tag: \(options.tag)")
            printer.print("at archive path: \(exportPath.pathString)")
        }

        // TODO: maybe need to clean at the end of the job after upload the executor.pkg
        try cleanArchive(exportArchivePath: exportPath, verbose: verbose)

        try await build(
            archs: archs,
            scheme: options.scheme,
            exportArchivePath: exportPath
        )

        let executorPath = exportPath.appending(component: options.scheme)

        try await assemblyBinary(
            archs: archs,
            scheme: options.scheme,
            exportArchivePath: exportPath,
            executablePath: executorPath,
            verbose: verbose
        )

        let developerIDApplication = try await securityFindIdentityUseCase.getDeveloperIDApplication()

        try await codeSign(
            developerIDApplication: developerIDApplication,
            scheme: options.scheme,
            executorPath: executorPath,
            verbose: verbose
        )

        let developerIDInstaller = try await securityFindIdentityUseCase.getDeveloperIDInstaller()

        let pkgPath = exportPath
            .appending(component: "\(options.scheme).pkg")

        let pkgroot = exportPath.appending(component: "pkgroot")

        try await createContainerFolder(
            scheme: options.scheme,
            executablePath: executorPath,
            pkgrootContainer: pkgroot,
            verbose: verbose
        )

        try await makePkg(
            scheme: options.scheme,
            tag: options.tag,
            exportArchivePath: exportPath,
            developerIDInstaller: developerIDInstaller,
            executablePath: executorPath,
            pkgPath: pkgPath,
            pkgrootContainer: pkgroot,
            verbose: verbose
        )

        try await notarizeAndVerify(
            scheme: options.scheme,
            tag: options.tag,
            pkgPath: pkgPath,
            verbose: verbose
        )
    }

    private func cleanArchive(
        exportArchivePath: AbsolutePath,
        verbose: Bool
    ) throws {
        printer.print("Starting to clean the archive...")
        defer {
            printer.print("Stoped to clean the archive...")
        }
        guard fileManager.isDirectory(at: exportArchivePath.path) else {
            if verbose {
                printer.print("archive is clean: \(exportArchivePath.pathString)")
            }
            return
        }

        try fileManager.removeItem(at: exportArchivePath.path)
    }

    private func build(
        archs: Set<SwiftBuildArch>,
        scheme: String,
        exportArchivePath: AbsolutePath
    ) async throws {
        for arch in archs {
            printer.print("Staring build for \(arch.rawValue)")
            try await swiftBuildService.build(
                arch: arch,
                parameters: [],
                creationLogsPath: currentDirectory.appending(component: "log_\(arch).log"),
                fileManager: fileManager,
                verbose: verbose
            )
            printer.print("Ending build for \(arch.rawValue)")
        }
    }

    private func assemblyBinary(
        archs: Set<SwiftBuildArch>,
        scheme: String,
        exportArchivePath: AbsolutePath,
        executablePath: AbsolutePath,
        verbose: Bool
    ) async throws {
        printer.print("Starting assembly binaries...")
        defer {
            printer.print("Ending assembly binaries...")
        }
        var binPaths: [String] = []
        for arch in archs {
            if let binPath = try? await swiftBuildService.showBuildPath(
                arch: arch,
                parameters: [],
                verbose: verbose
            ) {
                binPaths.append(binPath.appending("/\(scheme)"))
            }
        }

        if verbose {
            printer.print("binPaths:")
            printer.print(binPaths.joined(separator: "\n"))
        }

        if !fileManager.isDirectory(at: exportArchivePath.path) {
            try fileManager.createDirectory(
                at: exportArchivePath.path,
                withIntermediateDirectories: true,
                attributes: [:]
            )
        }

        var lipoParameters = [
            "-create"
        ]
        lipoParameters += binPaths
        lipoParameters += ["-output", executablePath.pathString]

        try await lipoService.lipo(
            parameters: lipoParameters,
            verbose: verbose
        )

        let infoLipo = try await lipoService.lipo(
            parameters: ["-info", executablePath.pathString],
            verbose: verbose
        )

        if verbose {
            printer.print(infoLipo)
        }
    }

    private func codeSign(
        developerIDApplication: String,
        scheme: String,
        executorPath: AbsolutePath,
        verbose: Bool
    ) async throws {
        printer.print("Starting codesign...")
        defer {
            printer.print("Ending codesign...")
        }
        try await codesignServices.codesign(
            parameters: [
                "--sign", "\(developerIDApplication)", "--options", "runtime",
                "--timestamp", executorPath.pathString
            ],
            verbose: verbose
        )

        try await codesignServices.codesign(
            parameters: [
                "--display", "--verbose", executorPath.pathString
            ],
            verbose: verbose
        )
    }

    /// Move all binaries inside one folder to be able to package it
    ///
    /// - Parameters:
    ///   - scheme: The scheme
    ///   - executablePath: The executable path
    ///   - pkgrootContainer: The pkgContainer root
    ///   - verbose: The verbose mode
    private func createContainerFolder(
        scheme: String,
        executablePath: AbsolutePath,
        pkgrootContainer: AbsolutePath,
        verbose: Bool
    ) async throws {
        try removePkgroot(at: pkgrootContainer, verbose: verbose)

        try createPkgroot(at: pkgrootContainer, forScheme: scheme, verbose: verbose)

        var copyFiles = [executablePath]

        copyFiles += try await findBinariesPath(
            scheme: scheme,
            verbose: verbose
        )

        try copyFiles.forEach {
            try fileManager
                .copyItem(
                    atPath: $0.pathString,
                    toPath: pkgrootContainer.appending(component: $0.basename).pathString
                )
        }

        if fileManager.fileExists(atPath: executablePath.pathString) {
            try fileManager.removeItem(at: executablePath.path)
        }
    }

    private func makePkg(
        scheme: String,
        tag: String,
        exportArchivePath: AbsolutePath,
        developerIDInstaller: String,
        executablePath: AbsolutePath,
        pkgPath: AbsolutePath,
        pkgrootContainer: AbsolutePath,
        verbose: Bool
    ) async throws {
        printer.print("Starting making pkg...")
        defer { printer.print("Ending making pkg...") }

        let bundleID = defaultBundleID + "." + scheme
        let pkgTmp = exportArchivePath
            .appending(component: "\(scheme)-temporary.pkg")

        try await pkgRun(
            bundleID: bundleID,
            exportArchivePath: exportArchivePath,
            scheme: scheme,
            tag: tag,
            pkg: pkgTmp,
            pkgroot: pkgrootContainer,
            verbose: verbose
        )

        try await productBuildRun(
            bundleID: bundleID,
            tag: tag,
            pkg: pkgPath,
            pkgTmp: pkgTmp,
            developerIDInstaller: developerIDInstaller,
            verbose: verbose
        )

        if fileManager.fileExists(atPath: pkgTmp.pathString) {
            try fileManager.removeItem(at: pkgTmp.path)
        }
    }

    private func removePkgroot(
        at pkgroot: AbsolutePath,
        verbose: Bool
    ) throws {
        guard fileManager.isDirectory(at: pkgroot.path) else {
            if verbose {
                printer.print("pkgroot folder: \(pkgroot.pathString) is not exist.")
            }
            return
        }

        if verbose {
            printer.print("Remove folder: \(pkgroot.pathString)")
        }

        try fileManager.removeItem(at: pkgroot.path)
    }

    private func createPkgroot(
        at pkgroot: AbsolutePath,
        forScheme scheme: String,
        verbose: Bool
    ) throws {
        if verbose {
            printer.print("Create folder: \(pkgroot.pathString)")
        }
        let executablePath = pkgroot.appending(component: scheme)

        try fileManager.createDirectory(
            at: pkgroot.path,
            withIntermediateDirectories: true,
            attributes: [:]
        )

        if fileManager.fileExists(atPath: executablePath.pathString) {
            if verbose {
                printer.print("Remove executable: \(executablePath.pathString)")
            }
            try fileManager.removeItem(at: executablePath.path)
        }
    }

    private func findBinariesPath(
        scheme: String,
        verbose: Bool
    ) async throws -> [AbsolutePath] {
        var copyFiles: [AbsolutePath] = []

        if let first = archs.first {
            let executorPathBuild = try await swiftBuildService.showBuildPath(
                arch: first,
                parameters: [],
                verbose: verbose
            )
            if let executorPathBuildPath = try? AbsolutePath(validating: executorPathBuild) {
                copyFiles += executorPathBuildPath.glob(pattern: "\(scheme)_*.bundle")
            }
        }

        if verbose {
            printer.print("copyFiles:")
            printer.print(copyFiles.map(\.pathString).joined(separator: "\n"))
        }

        return copyFiles
    }

    private func pkgRun(
        bundleID: String,
        exportArchivePath: AbsolutePath,
        scheme: String,
        tag: String,
        pkg: AbsolutePath,
        pkgroot: AbsolutePath,
        verbose: Bool
    ) async throws {
        printer.print("Starting pkg...")
        defer {
            printer.print("Ending pkg...")
        }

        try await pkgServices.pkgbuild(
            parameters: [
                "--root", pkgroot.pathString, "--identifier", bundleID, "--version",
                tag, "--install-location", "/usr/local/bin/", pkg.pathString
            ],
            verbose: verbose
        )
    }

    private func productBuildRun(
        bundleID: String,
        tag: String,
        pkg: AbsolutePath,
        pkgTmp: AbsolutePath,
        developerIDInstaller: String,
        verbose: Bool
    ) async throws {
        printer.print("Starting productbuild...")
        defer {
            printer.print("Ending productbuild...")
        }
        try await pkgServices.productBuild(
            parameters: [
                "--package", pkgTmp.pathString, "--identifier", bundleID, "--version",
                tag, "--sign", "\(developerIDInstaller)", pkg.pathString
            ],
            verbose: verbose
        )
    }

    private func notarize(
        scheme: String,
        tag: String,
        pkgPath: AbsolutePath,
        verbose: Bool
    ) async throws {
        printer.print("Starting notarization...")
        defer {
            printer.print("Ending notarization...")
            try? appleAPITokenOperation.unloadFastlaneAPIToken()
            try? appleAPITokenOperation.deleteFastlaneAPITokenFile()
        }

        let appleAPIToken = try appleAPITokenOperation
            .loadFastlaneAPIToken()

        let auth = XcodeAuth(
            issuerID: appleAPIToken.issuerID,
            privateKeyID: appleAPIToken.keyID,
            privateKey: appleAPIToken.key.privateKeyContent(),
            appleAPITokenDirectory: appleAPITokenOperation.directory
        )

        let uploadResult = try await notaryToolOperation
            .submit(
                exportFile: pkgPath,
                xcodeAuth: auth,
                force: false
            )

        if verbose {
            printer.print("id: \(uploadResult.id)")
            printer.print("message: \(uploadResult.message)")
            printer.print("status: \(uploadResult.status)")
        }

        guard uploadResult.status != "Invalid" else {
            throw DeployServiceError.invalidNotarization(
                id: uploadResult.id,
                message: uploadResult.message,
                status: uploadResult.status
            )
        }

        if uploadResult.status == "Accepted" {
            printer.print(
                "🎉 The build was accepted for notarization. Please wait a few minutes for the result."
            )
        }
    }

    private func verify(
        scheme: String,
        tag: String,
        pkgPath: AbsolutePath,
        verbose: Bool
    ) async throws {
        printer.print("Starting verification...")
        defer {
            printer.print("Ending verification...")
        }

        try await staplerOperation.staple(
            exportFile: pkgPath,
            verbose: verbose
        )

        try await pkgServices.spctl(
            exportFile: pkgPath,
            verbose: verbose
        )
    }

    private func notarizeAndVerify(
        scheme: String,
        tag: String,
        pkgPath: AbsolutePath,
        verbose: Bool
    ) async throws {
        try await notarize(
            scheme: scheme,
            tag: tag,
            pkgPath: pkgPath,
            verbose: verbose
        )
        try await verify(
            scheme: scheme,
            tag: tag,
            pkgPath: pkgPath,
            verbose: verbose
        )
    }
}

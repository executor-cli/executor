import ArchiveKit
import DestinationDevices
@preconcurrency import ExecutorCore
import Foundation
import SecurityKit
import SwiftPackage
import XcodeBuild

struct DeployServiceNotarizeSPMZip: DeployService, Sendable {
    private let swiftBuildService: any SwiftBuildService
    private let lipoService: any LipoService
    private let securityFindIdentityUseCase: any SecurityFindIdentityUseCase
    private let fileManager: FileManagerProtocol
    private let currentDirectory: AbsolutePath
    private let verbose: Bool
    private let defaultBundleID: String
    private let codesignServices: any CodesignServices
    private let archiveService: any ArchiveService
    private let printer: any Printer
    private let archs: Set<SwiftBuildArch>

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
        verbose: Bool
    ) {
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

        let pkgroot = exportPath.appending(component: "pkgroot")

        try await createContainerFolder(
            scheme: options.scheme,
            executablePath: executorPath,
            pkgrootContainer: pkgroot,
            verbose: verbose
        )

        let destinationPath = exportPath
            .appending(component: "\(options.scheme).zip")

        try await zipSources(
            pkgroot: pkgroot,
            destination: destinationPath,
            verbose: verbose
        )
    }

    private func zipSources(
        pkgroot: AbsolutePath,
        destination: AbsolutePath,
        verbose: Bool
    ) async throws {
        try await archiveService.archive(
            pkgroot,
            into: destination.parentDirectory,
            named: destination.basename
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
}

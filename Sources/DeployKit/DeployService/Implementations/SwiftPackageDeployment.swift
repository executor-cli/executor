import ExecutorCore
import Foundation
import SecurityKit
import SwiftPackage

/// Both package formats build and sign the same executable before packaging.
protocol SwiftPackageDeployment: DeploymentWorkflow {
    var swiftBuildService: any SwiftBuildService { get }
    var lipoService: any LipoService { get }
    var securityFindIdentityUseCase: any SecurityFindIdentityUseCase { get }
    var fileManager: FileManagerProtocol { get }
    var currentDirectory: AbsolutePath { get }
    var verbose: Bool { get }
    var codesignServices: any CodesignServices { get }
    var printer: any Printer { get }
    var archs: Set<SwiftBuildArch> { get }
}

extension SwiftPackageDeployment {
    func signedExecutable(
        _ options: DeployServiceParameters,
        log: DeploymentLog?
    ) async throws -> AbsolutePath {
        let exportPath = options.exportArchivePath
        let executable = exportPath.appending(component: options.scheme)
        if verbose {
            printer.print("Building signed executable...")
            printer.print("app: \(options.scheme) for tag: \(options.tag)")
        }
        try cleanArchive(log: log, exportArchivePath: exportPath, verbose: verbose)
        try await build(log: log)
        try await assemblyBinary(
            log: log, scheme: options.scheme, exportArchivePath: exportPath, executablePath: executable
        )
        let identity = try await applicationIdentity(log)
        try await codeSign(log: log, developerIDApplication: identity, executorPath: executable)
        return executable
    }

    private func applicationIdentity(_ log: DeploymentLog?) async throws -> String {
        log?.start("Developer ID Application lookup")
        let identity = try await securityFindIdentityUseCase.getDeveloperIDApplication()
        log?.finish()
        return identity
    }

    private func cleanArchive(
        log: DeploymentLog?,
        exportArchivePath: AbsolutePath,
        verbose: Bool
    ) throws {
        log?.start("cleaning export directory \(exportArchivePath)")
        guard fileManager.isDirectory(at: exportArchivePath.path) else {
            if verbose {
                printer.print("archive is clean: \(exportArchivePath.pathString)")
            }
            log?.finish()
            return
        }

        try fileManager.removeItem(at: exportArchivePath.path)
        log?.finish()
    }

    /// Swift Build can share one Products/Release directory across target architectures.
    /// Keep each slice available until lipo has read both binaries.
    private func buildParameters(for arch: SwiftBuildArch) -> [String] {
        guard archs.count > 1 else { return [] }

        return ["--scratch-path", ".build/executor-notary/\(arch.rawValue)"]
    }

    private func build(log: DeploymentLog?) async throws {
        for arch in archs {
            log?.start("Swift build for \(arch.rawValue)")
            try await swiftBuildService.build(
                arch: arch,
                parameters: buildParameters(for: arch),
                creationLogsPath: currentDirectory.appending(component: "log_\(arch).log"),
                fileManager: fileManager,
                verbose: verbose
            )
            log?.finish()
        }
    }

    private func assemblyBinary(
        log: DeploymentLog?,
        scheme: String,
        exportArchivePath: AbsolutePath,
        executablePath: AbsolutePath
    ) async throws {
        var binPaths: [String] = []
        for arch in archs {
            log?.start("resolving build path for \(arch.rawValue)")
            let binPath = try await swiftBuildService.showBuildPath(
                arch: arch,
                parameters: buildParameters(for: arch),
                verbose: verbose
            )
            log?.finish()
            binPaths.append(binPath.appending("/\(scheme)"))
        }

        if verbose {
            printer.print("binPaths:")
            printer.print(binPaths.joined(separator: "\n"))
        }

        log?.start("assembling universal binary \(executablePath)")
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

        log?.finish()
        log?.start("checking architectures in \(executablePath)")
        let infoLipo = try await lipoService.lipo(
            parameters: ["-info", executablePath.pathString],
            verbose: verbose
        )

        if verbose {
            printer.print(infoLipo)
        }
        log?.finish()
    }

    private func codeSign(
        log: DeploymentLog?,
        developerIDApplication: String,
        executorPath: AbsolutePath
    ) async throws {
        log?.start("codesign \(executorPath)")
        try await codesignServices.codesign(
            parameters: [
                "--sign", "\(developerIDApplication)", "--options", "runtime",
                "--timestamp", executorPath.pathString
            ],
            verbose: verbose
        )

        log?.finish()
        log?.start("inspecting signature of \(executorPath)")
        try await codesignServices.codesign(
            parameters: [
                "--display", "--verbose", executorPath.pathString
            ],
            verbose: verbose
        )
        log?.finish()
    }

    /// Move all binaries inside one folder to be able to package it
    ///
    /// - Parameters:
    ///   - scheme: The scheme
    ///   - executablePath: The executable path
    ///   - pkgrootContainer: The pkgContainer root
    ///   - verbose: The verbose mode
    func createContainerFolder(
        log: DeploymentLog?,
        scheme: String,
        executablePath: AbsolutePath,
        pkgrootContainer: AbsolutePath,
        verbose: Bool
    ) async throws {
        log?.start("staging package contents in \(pkgrootContainer)")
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
        log?.finish()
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
                parameters: buildParameters(for: first),
                verbose: verbose
            )
            let executorPathBuildPath = try AbsolutePath(validating: executorPathBuild)
            copyFiles += executorPathBuildPath.glob(pattern: "\(scheme)_*.bundle")
        }

        if verbose {
            printer.print("copyFiles:")
            printer.print(copyFiles.map(\.pathString).joined(separator: "\n"))
        }

        return copyFiles
    }
}

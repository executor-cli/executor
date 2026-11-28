import ArchiveKit
import CommandLineKit
@preconcurrency import ExecutorCore
import Foundation

struct SwiftBuildExecutableRunnerDefault: SwiftCliBuildRunner.Runner, Sendable {
    private let swiftReleaseUseCase: any SwiftReleaseUseCase
    private let fileManager: FileManagerProtocol
    private let currentDirectory: AbsolutePath
    private let verbose: Bool
    private let defaultBundleID: String
    private let archiveService: any ArchiveService
    private let printer: any Printer

    init(
        swiftReleaseUseCase: any SwiftReleaseUseCase,
        archiveService: any ArchiveService,
        printer: any Printer,
        defaultBundleID: String,
        currentDirectory: AbsolutePath = .currentWorkingDirectory,
        fileManager: FileManagerProtocol = FileManager.default,
        verbose: Bool
    ) {
        self.swiftReleaseUseCase = swiftReleaseUseCase
        self.defaultBundleID = defaultBundleID
        self.currentDirectory = currentDirectory
        self.archiveService = archiveService
        self.printer = printer
        self.fileManager = fileManager
        self.verbose = verbose
    }

    func build(options: SwiftCliBuildRunner.Options) async throws {
        let exportPath = options.exportArchivePath

        if verbose {
            printer.print("Starting to notarize the app...")
            printer.print("app: \(options.scheme) for tag: \(options.tag)")
            printer.print("at archive path: \(exportPath.pathString)")
            printer.print(
                "export for: \(options.archs.joined(separator: ", ")), on: \(options.platform)"
            )
        }

        // TODO: maybe need to clean at the end of the job after upload the executor.pkg
        try cleanArchive(exportArchivePath: exportPath, verbose: verbose)

        for arch in options.archs {
            // Actually the swift build does not working inside `CommandLineKit`,
            // the command block the execution of the script.
            // So we need to build the app separately and then create the package.
            if options.platform == .darwin {
                try await build(
                    arch: arch,
                    scheme: options.scheme,
                    exportArchivePath: exportPath
                )
            }

            let pkgroot = exportPath.appending(component: "pkgroot")

            try await createContainerFolder(
                arch: arch,
                scheme: options.scheme,
                pkgrootContainer: pkgroot,
                verbose: verbose
            )

            var finalTarGz = fileName(
                arch: arch, platform: options.platform, scheme: options.scheme
            )
            finalTarGz += "." + archiveService.extensionName

            let destinationPath =
                exportPath
                    .appending(component: finalTarGz)

            try await zipSources(
                pkgroot: pkgroot,
                destination: destinationPath,
                verbose: verbose
            )
        }
    }

    private func fileName(
        arch: String,
        platform: SwiftBuildPlatform,
        scheme: String
    ) -> String {
        if arch == "x86_64" {
            "\(scheme)-\(platform.rawValue)-amd64"
        } else {
            "\(scheme)-\(platform.rawValue)-\(arch)"
        }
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
        arch: String,
        scheme: String,
        exportArchivePath: AbsolutePath
    ) async throws {
        printer.print("Staring build for \(arch)")
        try await swiftReleaseUseCase.release(
            arch: arch,
            scheme: scheme,
            verbose: verbose
        )
        printer.print("Ending build for \(arch)")
    }

    /// Move all binaries inside one folder to be able to package it
    ///
    /// - Parameters:
    ///   - scheme: The scheme
    ///   - pkgrootContainer: The pkgContainer root
    ///   - verbose: The verbose mode
    private func createContainerFolder(
        arch: String,
        scheme: String,
        pkgrootContainer: AbsolutePath,
        verbose: Bool
    ) async throws {
        try removePkgroot(at: pkgrootContainer, verbose: verbose)

        try createPkgroot(at: pkgrootContainer, forScheme: scheme, verbose: verbose)

        let copyFiles = try await findBinariesPath(
            arch: arch,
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
        arch: String,
        scheme: String,
        verbose: Bool
    ) async throws -> [AbsolutePath] {
        var copyFiles: [AbsolutePath] = []

        let executorPathBuildPath = try await swiftReleaseUseCase.getReleasePath(
            arch: arch,
            verbose: verbose
        )

        copyFiles += [executorPathBuildPath.appending(component: scheme)]

        copyFiles +=
            executorPathBuildPath.glob(pattern: "\(scheme)_*.bundle")
            + executorPathBuildPath
            .glob(pattern: "\(scheme)_*.resources")

        if verbose {
            printer.print("copyFiles:")
            printer.print(copyFiles.map(\.pathString).joined(separator: "\n"))
        }

        return copyFiles
    }
}

extension SwiftBuildArch {
    var fileNameExtension: String {
        switch self {
        case .arm: "arm64"
        case .x86: "amd64"
        }
    }
}

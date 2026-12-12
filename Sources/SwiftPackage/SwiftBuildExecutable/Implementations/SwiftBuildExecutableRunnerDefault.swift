import ArchiveKit
import CommandLineKit
@preconcurrency import ExecutorCore
import Foundation
import LoggingKitWrapper

struct SwiftBuildExecutableRunnerDefault: SwiftCliBuildRunner.Runner, Sendable {
    private let swiftReleaseUseCase: any SwiftReleaseUseCase
    private let fileManager: FileManagerProtocol
    private let currentDirectory: AbsolutePath
    private let verbose: Bool
    private let defaultBundleID: String
    private let archiveService: any ArchiveService
    private let logger: (any LoggerWrapper)?
    private let printer: any Printer

    init(
        swiftReleaseUseCase: any SwiftReleaseUseCase,
        archiveService: any ArchiveService,
        printer: any Printer,
        defaultBundleID: String,
        currentDirectory: AbsolutePath = .currentWorkingDirectory,
        fileManager: FileManagerProtocol = FileManager.default,
        verbose: Bool,
        logger: (any LoggerWrapper)? = nil
    ) {
        self.logger = logger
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

        var log = ExportLog(logger: logger, printer: printer, verbose: verbose)
        do {
            log.start("clean export directory")
            try cleanArchive(exportArchivePath: exportPath)
            log.finish()

            for arch in options.archs {
                // Linux exports an existing build.
                if options.platform == .darwin {
                    log.start("build executable")
                    try await swiftReleaseUseCase.release(
                        arch: arch,
                        scheme: options.scheme,
                        verbose: verbose
                    )
                    log.finish()
                }

                log.start("stage binaries")
                let pkgroot = exportPath.appending(component: "pkgroot")
                try await createContainerFolder(arch: arch, scheme: options.scheme, pkgrootContainer: pkgroot)
                log.finish()

                log.start("package executable")
                let name = fileName(arch: arch, platform: options.platform, scheme: options.scheme)
                try await archiveService.archive(
                    pkgroot, into: exportPath, named: name + "." + archiveService.extensionName
                )
                log.finish()
            }
        } catch {
            log.failure()
            throw error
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

    private func cleanArchive(exportArchivePath: AbsolutePath) throws {
        if fileManager.isDirectory(at: exportArchivePath.path) {
            try fileManager.removeItem(at: exportArchivePath.path)
        }
    }

    /// Move all binaries inside one folder to be able to package it
    ///
    /// - Parameters:
    ///   - scheme: The scheme
    ///   - pkgrootContainer: The pkgContainer root
    private func createContainerFolder(
        arch: String,
        scheme: String,
        pkgrootContainer: AbsolutePath
    ) async throws {
        try cleanArchive(exportArchivePath: pkgrootContainer)

        try createPkgroot(at: pkgrootContainer, forScheme: scheme)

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

    private func createPkgroot(at pkgroot: AbsolutePath, forScheme scheme: String) throws {
        let executablePath = pkgroot.appending(component: scheme)

        try fileManager.createDirectory(
            at: pkgroot.path,
            withIntermediateDirectories: true,
            attributes: [:]
        )

        if fileManager.fileExists(atPath: executablePath.pathString) {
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

/// Local to one export so concurrent runs cannot mix their active steps.
private struct ExportLog {
    let logger: (any LoggerWrapper)?
    let printer: any Printer
    let verbose: Bool
    var step: StaticString = "prepare export"

    mutating func start(_ operation: StaticString) {
        step = operation
        progress("Starting")
    }

    func finish() {
        progress("Finished")
    }

    func failure() {
        if let logger {
            logger.error(for: Self.self, message: "[swift-export] Failed \(step)")
        } else {
            printer.print("[swift-export] Failed \(step)")
        }
    }

    private func progress(_ event: StaticString) {
        if let logger {
            if verbose {
                logger.debug(for: Self.self, message: "[swift-export] \(event) \(step)")
            }
        } else {
            printer.print("[swift-export] \(event) \(step)")
        }
    }
}

import ArchiveKit
import CommandLineKit
import DestinationDevices
import ExecutorCore
import Files
import Foundation
import Path

struct XcodeBuildServicesExportXCTRunner: XcodeBuildServices {
    func build(
        forType type: XcodeBuildType,
        parameters: XcodeBuildParameters,
        verbose: Bool
    ) async throws {
        guard parameters.scheme != nil else {
            throw BuildInputParserError.notFoundRequiredParameter("scheme")
        }

        let exportConfigurator = try await XcodeBuildRunnerConfigurator()
            .setType(.buildForTesting)
            .setScheme(parameters: parameters)
            .setDebug()
            .setPlatform(.iOS, isGeneric: .enable)
            .setDerivedData(parameters: parameters)
            .setVerbose(verbose)

        let arguments = try exportConfigurator.build()

        try await CommandRunner.stream(
            .init("/usr/bin/xcrun", arguments: arguments),
            outputHandler: CommandShellDataHandlerXcbeautify(),
            errorHandler: CommandShellDataHandlerXcbeautify(preserveUnbeautifiedLines: true),
            verbose: verbose
        )
    }
}

/// Create XCTRunner archive
public enum XcodeBuildServicesExportXCTRunnerArchive {
    /// Exports the Xcode test runner build artifacts as an archive.
    ///
    /// This function cleans up non-essential build products (e.g. deletes files that are not `.app` or
    /// `.appex`),
    /// prepares a destination folder (either temporary or provided), renames `.xctestrun` files to match the
    /// scheme name,
    /// and archives the result into a compressed file.
    ///
    /// - Parameters:
    ///   - archiveName: The name to use for the output archive.
    ///   - parameters: The Xcode build parameters containing the scheme and derived data path.
    ///   - exportPath: An optional path where the archive should be saved. Defaults to a temporary location.
    ///   - archiveService: A service the archive and unarchive files and folders
    /// - Throws: Rethrows errors from file operations and path handling if any part of the process fails.
    public static func export(
        archiveName: String,
        parameters: XcodeBuildParameters,
        exportPath: AbsolutePath? = nil,
        archiveService: any ArchiveService = ArchiveServiceFactory.make()
    ) async throws {
        let derivedData = try parameters.derivedData.unwrap()
        let outputFolder = try Folder(path: derivedData.pathString)
        let productsFolder = try outputFolder.subfolder(at: "Build/Products")
        let debugFolder = try productsFolder.subfolder(at: "Debug-iphoneos")

        try debugFolder.files.forEach {
            try $0.delete()
        }

        try debugFolder.subfolders.forEach { folder in
            // we keep ".app" and ".appex" folders as they are dependencies listed in the xctestrun
            if !(folder.extension?.starts(with: "app") ?? false) {
                try folder.delete()
            }
        }

        // Move to tmp destination
        let exportArchivePath = exportPath ?? .temporary

        try FileManager.default.createDirectory(at: exportArchivePath.path, withIntermediateDirectories: true)

        let tmpDirectory = try Folder(path: exportArchivePath.pathString)

        let destination = try tmpDirectory.createSubfolder(
            at: parameters.scheme!
        )
        // cleanup
        if !destination.isEmpty(includingHidden: true) {
            try destination.empty(includingHidden: true)
        }

        try outputFolder.subfolder(at: "Build/Products/")
            .files
            .forEach { file in
                if file.extension == "xctestrun" {
                    try file.rename(to: parameters.scheme!, keepExtension: true)
                }
            }

        try outputFolder.subfolder(at: "Build/Products/")
            .moveContents(to: destination)

        // Archive the folder
        try await archiveService.archive(
            AbsolutePath(validating: destination.path),
            into: AbsolutePath(validating: tmpDirectory.path),
            named: archiveName
        )
    }
}

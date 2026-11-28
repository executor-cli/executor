import ExecutorCore
import Foundation

/// The archive error
public enum ArchiveError: Error, Equatable {
    /// if the archive, compression, or encoding streams could not be created or fail to write.
    case archiveFailure
    /// if the `destination` or `source` path is invalid.
    case wrongPath
    /// if the source path cannot be converted.
    case compressDirectoryContents
    case notFoundCli(String)
}

/// The archive service
public protocol ArchiveService: Sendable {
    /// The archive extension name
    var extensionName: String { get }

    /// Archives the contents of a directory into a compressed Apple Archive (.aar) file.
    ///
    /// This function creates a compressed archive using the LZFSE algorithm. It reads the contents of the
    /// specified
    /// source directory, encodes them with a defined key set, compresses the data, and writes it to a
    /// destination
    /// file.
    ///
    /// - Parameters:
    ///   - source: The absolute path to the directory that should be archived.
    ///   - destination: The absolute path where the archive will be created. Defaults to a temporary path.
    ///   - named: The name of the archive file without extension. Defaults to "archive".
    ///
    /// - Throws:
    ///   - `ArchiveError.archiveFailure` if the archive, compression, or encoding streams could not be
    /// created or
    /// fail to write.
    ///   - `ArchiveError.compressDirectoryContents` if the source path cannot be converted.
    ///   - `ArchiveError.wrongPath` if the `destination` or `source` path is invalid.
    func archive(
        _ source: AbsolutePath,
        into destination: AbsolutePath,
        named: String
    ) async throws

    /// Extracts the contents of a compressed Apple Archive (.aar) file into a specified directory.
    ///
    /// This function reads an archive created using the Apple Archive framework, decompresses its contents,
    /// and extracts them to a destination folder named after the archive. If the destination folder does not
    /// exist,
    /// it will be created.
    ///
    /// - Parameters:
    ///   - source: The base directory containing the archive.
    ///   - named: The name of the archive file without its extension.
    ///
    /// - Throws:
    ///   - `ArchiveError.archiveFailure` if the file stream, decompression stream, decode stream,
    ///     or extract stream cannot be created or fails during processing.
    ///   - `ArchiveError.wrongPath` if the destination path is invalid or cannot be created.
    func unarchive(
        _ source: AbsolutePath,
        named: String
    ) throws
}

extension ArchiveService {
    /// The file extension produced by this archive format, empty string by default.
    public var extensionName: String {
        ""
    }
}

extension AbsolutePath? {
    /// Get AbsolutePath otherwise is throw an error
    public func unwrap() throws -> AbsolutePath {
        switch self {
        case let .some(path): return path
        case .none: throw ArchiveError.wrongPath
        }
    }
}

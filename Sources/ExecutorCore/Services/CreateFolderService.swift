import Foundation

// MARK: Input Protocol

/// Protocol for creating folders in the file system.
public protocol CreateFolderService {
    /// Creates a directory at the specified path with optional attributes and intermediate directories.
    ///
    /// This method allows the creation of a directory at the provided path. If the specified path does not
    /// exist,
    /// it can optionally create all intermediate directories as well. You can also provide custom attributes
    /// such
    /// as permissions or creation date.
    ///
    /// - Parameters:
    ///   - path: The file system path where the directory will be created.
    ///   - createIntermediates: A Boolean flag that indicates whether to create intermediate directories
    /// along the
    ///     path if they do not exist. Pass `true` to create intermediate directories, otherwise `false`.
    ///   - attributes: An optional dictionary of attributes to apply to the directory (e.g.,
    /// `.posixPermissions`).
    ///
    /// - Throws: Throws an error if the directory could not be created, such as if the path is invalid or
    /// permissions are insufficient.
    func createDirectory(
        atPath path: String,
        withIntermediateDirectories createIntermediates: Bool,
        attributes: [FileAttributeKey: Any]?
    ) throws
}

// MARK: Conformance to CreateFolderService

extension FileManager: CreateFolderService {}

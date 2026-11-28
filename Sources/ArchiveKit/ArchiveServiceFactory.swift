@preconcurrency import ExecutorCore

/// Archive service factory
public enum ArchiveServiceFactory {
    /// Make a new archive service
    public static func make() -> ArchiveService {
#if os(macOS)
        ArchiveServiceApple()
#else
        ArchiveServiceLinux()
#endif
    }

    /// Creates a new ZIP archive service using command-line tools.
    /// - Parameter verbose: Whether to enable verbose output. Defaults to `false`.
    /// - Returns: An archive service instance that uses the `zip` command-line tool.
    public static func makeZipCLI(verbose: Bool = false) -> any ArchiveService {
        ArchiveServiceZip(verbose: verbose)
    }

    /// Creates a new ZIP archive service using command-line tools.for cli execution
    ///
    /// The difference between `makeZipCLI` is on this service we can save many files inside a folder on final
    /// zip file
    ///
    /// - Parameter verbose: Whether to enable verbose output. Defaults to `false`.
    /// - Returns: An archive service instance that uses the `zip` command-line tool.
    public static func makeArchivesZipCLI(verbose: Bool = false) -> any ArchiveService {
        ArchiveServiceCliZip(verbose: verbose)
    }

    /// Creates an archive service backed by `tar` with gzip compression.
    public static func makeArchiveTarGz(verbose: Bool = false) -> any ArchiveService {
        ArchiveServiceTarGz(verbose: verbose)
    }
}

@testable import CodeCoverage

/// A factory for creating instances of `DestinationSimulator`.
///
/// The `DestinationSimulatorFactory` provides a static method to create a default instance of
/// `DestinationSimulator`.
public enum CommandRunnerServiceFactory {
    /// Creates and returns a default instance of `DestinationSimulator`.
    ///
    /// - Returns: A new instance of `DestinationSimulatorDefault`, which conforms to the
    /// `DestinationSimulator` protocol.
    public static func make(verbose: Bool = false) -> any CommandRunnerService {
#if os(macOS)
        CommandRunnerServiceXcrun(verbose: verbose)
#else
        CommandRunnerServiceLinux()
#endif
    }
}

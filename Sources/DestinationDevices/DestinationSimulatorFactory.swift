import ExecutorCore
import Foundation
import SemanticVersionKit

// MARK: - Factory

/// A factory for creating instances of `DestinationSimulator`.
///
/// The `DestinationSimulatorFactory` provides a static method to create a default instance of
/// `DestinationSimulator`.
///
/// - Note: This factory is deprecated. Use ``DestinationDevicesFactory`` instead.
@available(
    *,
    deprecated,
    renamed: "DestinationDevicesFactory",
    message: "Use DestinationDevicesFactory instead"
)
public enum DestinationSimulatorFactory: Sendable {
    /// Creates and returns a default instance of `DestinationSimulator`.
    ///
    /// - Parameter verbose: Whether to enable verbose logging. Defaults to `false`.
    /// - Returns: A new instance of `DestinationSimulatorDefault`, which conforms to the
    /// `DestinationSimulator` protocol.
    @available(
        *,
        deprecated,
        renamed: "DestinationDevicesFactory.make(verbose:)",
        message: "Change to use DestinationDevicesFactory instead"
    )
    public static func make(verbose: Bool = false) -> DestinationSimulator {
        DestinationDevicesFactory.makeDestinationSimulator(verbose: verbose)
    }

    /// Creates and returns a default instance of `DestinationDevices`.
    ///
    /// - Parameter verbose: Whether to enable verbose logging. Defaults to `false`.
    /// - Returns: A new instance conforming to the `DestinationDevices` protocol.
    @available(
        *,
        deprecated,
        renamed: "DestinationDevicesFactory.makeDestinationDevices(verbose:)",
        message: "Change to use DestinationDevicesFactory instead"
    )
    public static func makeDestinationDevices(verbose: Bool = false) -> any DestinationDevices {
        DestinationDevicesFactory.makeDestinationDevices(verbose: verbose)
    }
}

/// A factory for creating device-related service instances.
///
/// `DestinationDevicesFactory` provides static methods to create instances of various device-related
/// protocols including `DestinationSimulator`, `DestinationDevices`, `PlatformUseCase`, and
/// `DestinationRuntimes`.
///
/// The factory automatically handles platform differences, returning appropriate implementations
/// for macOS and Linux environments.
///
/// ## Usage
///
/// ```swift
/// // Create a destination simulator
/// let simulator = DestinationDevicesFactory.make()
///
/// // Create destination devices with verbose logging
/// let devices = DestinationDevicesFactory.makeDestinationDevices(verbose: true)
///
/// // Create a platform use case
/// let platformUseCase = DestinationDevicesFactory.makePlatformUseCase(
///     destinationSimulator: simulator
/// )
/// ```
public enum DestinationDevicesFactory: Sendable {
    /// Creates and returns a default instance of `DestinationSimulator`.
    ///
    /// On macOS, this creates a `DestinationSimulatorDefault` configured with the appropriate
    /// device services. On Linux, it returns a `DestinationSimulatorLinux` stub.
    ///
    /// - Parameters:
    ///   - runtimeFilterType: The runtime filter type. Default `.minorLatest` authorize minor latest
    ///   - verbose: Whether to enable verbose logging for underlying services.Defaults to `false`.
    /// - Returns: A new instance conforming to the `DestinationSimulator` protocol.
    public static func makeDestinationSimulator(
        runtimeFilterType: RuntimeFilterType = .minorLatest,
        verbose: Bool = false,
        log: ServiceLog = ServiceLog()
    ) -> DestinationSimulator {
#if os(macOS)
        let devicesService = makeDevicesService(verbose: verbose, log: log)
        let destinationDevices = DestinationDevicesDefault(
            service: devicesService
        )
        let semanticVersionValidationUseCase = SemanticVersionFactory.makeValidationUseCase(log: log)
        let destinationRuntimes = DestinationRuntimesDefault(
            destinationDevices: destinationDevices,
            semanticVersionValidationUseCase: semanticVersionValidationUseCase,
            runtimeFilterRuleUseCase: makeRuntimeFilterRuleUseCase(type: runtimeFilterType)(),
            versionExtractorUserCase: RuntimeVersionExtractorUseCaseDefault()
        )
        return DestinationSimulatorDefault(
            destinationDevices: destinationDevices,
            destinationRuntimes: destinationRuntimes
        )
#else
        DestinationSimulatorLinux()
#endif
    }

    /// Creates and returns a devices service instance.
    ///
    /// - Parameter verbose: Whether to enable verbose logging.
    /// - Returns: A new instance conforming to the `DevicesService` protocol.
    static func makeDevicesService(verbose: Bool, log: ServiceLog = ServiceLog()) -> any DevicesService {
        DevicesServiceDefault(verbose: verbose, log: log)
    }

    /// Creates and returns a default instance of `DestinationDevices`.
    ///
    /// On macOS, this creates a `DestinationDevicesDefault` configured with a device service.
    /// On Linux, it returns a `DestinationDevicesLinux` stub that throws errors for all operations.
    ///
    /// - Parameter verbose: Whether to enable verbose logging for underlying services.
    ///   Defaults to `false`.
    /// - Returns: A new instance conforming to the `DestinationDevices` protocol.
    public static func makeDestinationDevices(
        verbose: Bool = false,
        log: ServiceLog = ServiceLog()
    ) -> any DestinationDevices {
#if os(macOS)
        DestinationDevicesDefault(service: makeDevicesService(verbose: verbose, log: log))
#else
        DestinationDevicesLinux()
#endif
    }

    /// Creates and returns a `PlatformUseCase` instance.
    ///
    /// - Parameter destinationSimulator: The destination simulator to use for resolving
    ///   platform destinations.
    /// - Returns: A new instance conforming to the `PlatformUseCase` protocol.
    public func makePlatformUseCase(
        destinationSimulator: any DestinationSimulator
    ) -> any PlatformDestinationUseCase {
        PlatformDestinationUseCaseDefault(
            destinationSimulator: destinationSimulator
        )
    }

    /// Creates and returns a `PlatformUseCase` instance.
    ///
    /// This static method creates a `PlatformUseCaseDefault` configured with the provided
    /// destination simulator for generating platform destination strings.
    ///
    /// - Parameter destinationSimulator: The destination simulator to use for resolving
    ///   simulator identifiers.
    /// - Returns: A new instance conforming to the `PlatformUseCase` protocol.
    public static func makePlatformDestinationUseCase(
        destinationSimulator: any DestinationSimulator
    ) -> any PlatformDestinationUseCase {
        PlatformDestinationUseCaseDefault(
            destinationSimulator: destinationSimulator
        )
    }

    public static var defaultPlatformDestinationUseCase: any PlatformDestinationUseCase {
        PlatformDestinationUseCaseDefault(
            destinationSimulator: makeDestinationSimulator()
        )
    }

    /// Creates and returns a `DestinationRuntimes` instance.
    ///
    /// On macOS, this creates a `DestinationRuntimesDefault` configured with device services
    /// and platform verification. On Linux, it returns a `DestinationRuntimesLinux` stub.
    ///
    /// - Parameters:
    ///   - runtimeFilterType: The runtime filter type. Default `.minorLatest` authorize minor latest
    ///   - verbose: Whether to enable verbose logging for underlying services Defaults to `false`.
    /// - Returns: A new instance conforming to the `DestinationRuntimes` protocol.
    public static func makeDestinationRuntimes(
        runtimeFilterType: RuntimeFilterType = .minorLatest,
        verbose: Bool = false,
        log: ServiceLog = ServiceLog()
    ) -> DestinationRuntimes {
#if os(macOS)
        let devicesService = makeDevicesService(verbose: verbose, log: log)
        let destinationDevices = DestinationDevicesDefault(service: devicesService)
        let semanticVersionValidationUseCase = SemanticVersionFactory.makeValidationUseCase(log: log)
        return DestinationRuntimesDefault(
            destinationDevices: destinationDevices,
            semanticVersionValidationUseCase: semanticVersionValidationUseCase,
            runtimeFilterRuleUseCase: makeRuntimeFilterRuleUseCase(type: runtimeFilterType)(),
            versionExtractorUserCase: RuntimeVersionExtractorUseCaseDefault()
        )
#else
        DestinationRuntimesLinux()
#endif
    }

    static func makeRuntimeFilterRuleUseCase(type: RuntimeFilterType) -> RuntimeFilterRuleUseCaseFactory {
        switch type {
        case .latest:
            RuntimeFilterRuleUseCaseDefault.make
        case .minorLatest:
            RuntimeFilterRuleUseCaseMajorVersion.make
        }
    }

    public static func makeDestinationPrinter(type: DestinationPrinterType) -> DestinationPrinterFactory {
        switch type {
        case .table: DestinationPrinterTable.make
        }
    }
}

import Foundation
import SemanticVersionKit

public enum DestinationRuntimesError: Error {
    case canNotUseThisRunnerForThisVersion(
        productFamily: ProductFamily,
        runnerVersion: String,
        version: String?
    )
    case noRuntimeFoundForSpecifiedVersion(productFamily: ProductFamily, version: String)

    /// Can't use this command on linux
    case canNotRunOnLinux

    case canNotDetectSemanticVersion(String)

    case notValidVersionFormat(String)

    case notValidVersionProvided(String)
}

public protocol DestinationRuntimes: Sendable {
    func getRuntimeIdentifier(
        forProductFamily productFamily: ProductFamily,
        version: String?
    ) async throws -> String
    func getFirstRuntimeIdentifier(forProductFamily productFamily: ProductFamily) async throws -> String
}

struct DestinationRuntimesDefault: DestinationRuntimes {
    private let destinationDevices: any DestinationDevices
    private let semanticVersionValidationUseCase: any SemanticVersionValidationUseCase
    private let runtimeFilterRuleUseCase: any RuntimeFilterRuleUseCase
    private let versionExtractorUserCase: any RuntimeVersionExtractorUserCase

    init(
        destinationDevices: any DestinationDevices,
        semanticVersionValidationUseCase: any SemanticVersionValidationUseCase,
        runtimeFilterRuleUseCase: any RuntimeFilterRuleUseCase,
        versionExtractorUserCase: any RuntimeVersionExtractorUserCase
    ) {
        self.destinationDevices = destinationDevices
        self.semanticVersionValidationUseCase = semanticVersionValidationUseCase
        self.runtimeFilterRuleUseCase = runtimeFilterRuleUseCase
        self.versionExtractorUserCase = versionExtractorUserCase
    }

    func getRuntimeIdentifier(
        forProductFamily productFamily: ProductFamily,
        version: String?
    ) async throws -> String {
        if productFamily == .macOS {
            try await runtimeIdentifierForMacOS(version: version)
        } else {
            try await runtimeIdentifier(productFamily: productFamily, version: version)
        }
    }

    func getFirstRuntimeIdentifier(forProductFamily productFamily: ProductFamily) async throws -> String {
        let runtime = try await destinationDevices.getFirstRuntime(productFamily: productFamily)
        return runtime.identifier
    }

    // MARK: Runtime identifier for macOS or Runner

    private func runtimeIdentifierForMacOS(version: String?) async throws -> String {
        let runnerVersion = try await destinationDevices.getRunnerVersion()
        let expectedVersion = runtimeIdentifier(byVersion: version)
        guard try semanticVersionValidationUseCase.isMajorVersionValid(
            currentVersion: runnerVersion,
            expectedVersion: expectedVersion ?? runnerVersion
        ) else {
            throw DestinationRuntimesError.canNotUseThisRunnerForThisVersion(
                productFamily: .macOS,
                runnerVersion: runnerVersion,
                version: version
            )
        }

        return ProductFamily.macOS.rawValue
    }

    private func runtimeIdentifier(byVersion version: String?) -> String? {
        guard let expectedVersion = version else {
            return nil
        }
        guard let expectedSemanticVersion = try? versionExtractorUserCase.semanticVersion(
            for: expectedVersion
        ) else {
            return nil
        }

        return expectedSemanticVersion.description
    }

    // MARK: Runtime identifier for iOS, iPadOS or ...

    private func runtimeIdentifier(productFamily: ProductFamily, version: String?) async throws -> String {
        if let version {
            let identifier = try await destinationDevices
                .getRuntimes(productFamily: productFamily)
                .filter { runtimeFilterRuleUseCase.filter(runtime: $0, version: version) }
                .first?
                .identifier

            guard let identifier else {
                throw DestinationRuntimesError
                    .noRuntimeFoundForSpecifiedVersion(productFamily: productFamily, version: version)
            }

            return identifier
        } else {
            return try await destinationDevices
                .getFirstRuntime(productFamily: productFamily)
                .identifier
        }
    }
}

struct DestinationRuntimesLinux: DestinationRuntimes {
    func getRuntimeIdentifier(
        forProductFamily productFamily: ProductFamily,
        version: String?
    ) throws -> String {
        throw DestinationDevicesError.canNotRunOnLinux
    }

    func getFirstRuntimeIdentifier(forProductFamily productFamily: ProductFamily) throws -> String {
        throw DestinationDevicesError.canNotRunOnLinux
    }
}

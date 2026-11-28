import Foundation
import SemanticVersionKit

protocol RuntimeFilterRuleUseCase: Sendable {
    func filter(runtime: Runtime, version: String) -> Bool
}

/// The runtime filter type
public enum RuntimeFilterType {
    /// Filter runtime version using major version latest
    case latest
    /// Filter runtime version using minot version latest
    case minorLatest
}

typealias RuntimeFilterRuleUseCaseFactory = () -> any RuntimeFilterRuleUseCase

struct RuntimeFilterRuleUseCaseDefault: RuntimeFilterRuleUseCase {
    private let versionExtractorUserCase: any RuntimeVersionExtractorUserCase

    init(versionExtractorUserCase: any RuntimeVersionExtractorUserCase) {
        self.versionExtractorUserCase = versionExtractorUserCase
    }

    func filter(runtime: Runtime, version: String) -> Bool {
        let semanticVersionModel = try? versionExtractorUserCase.semanticVersion(for: version)

        guard let semanticVersionModel else {
            return false
        }
        guard let runtimeSemanticVersion = try? versionExtractorUserCase.semanticVersion(
            for: runtime.name
        ) else {
            return false
        }

        return semanticVersionModel >= runtimeSemanticVersion
    }

    static func make() -> RuntimeFilterRuleUseCase {
        RuntimeFilterRuleUseCaseDefault(
            versionExtractorUserCase: RuntimeVersionExtractorUseCaseDefault()
        )
    }
}

struct RuntimeFilterRuleUseCaseMajorVersion: RuntimeFilterRuleUseCase {
    private let versionExtractorUserCase: any RuntimeVersionExtractorUserCase

    init(versionExtractorUserCase: any RuntimeVersionExtractorUserCase) {
        self.versionExtractorUserCase = versionExtractorUserCase
    }

    func filter(runtime: Runtime, version: String) -> Bool {
        let semanticVersionModel = try? versionExtractorUserCase.semanticVersion(for: version)

        guard let semanticVersionModel else {
            return false
        }
        guard let runtimeSemanticVersion = try? versionExtractorUserCase.semanticVersion(
            for: runtime.name
        ) else {
            return false
        }
        guard semanticVersionModel.major == runtimeSemanticVersion.major else {
            return false
        }

        return semanticVersionModel >= runtimeSemanticVersion
    }

    static func make() -> RuntimeFilterRuleUseCase {
        RuntimeFilterRuleUseCaseMajorVersion(
            versionExtractorUserCase: RuntimeVersionExtractorUseCaseDefault()
        )
    }
}

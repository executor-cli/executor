import Foundation
import SemanticVersionKit

protocol RuntimeVersionExtractorUserCase: Sendable {
    func semanticVersion(for version: String) throws -> SemanticVersion
}

struct RuntimeVersionExtractorUseCaseDefault: RuntimeVersionExtractorUserCase {
    func semanticVersion(for version: String) throws -> SemanticVersion {
        let components = version.split(separator: " ")
        guard components.count >= 1, let last = components.last else {
            throw DestinationRuntimesError.canNotDetectSemanticVersion(version)
        }
        guard let semanticVersion = SemanticVersion(String(last)) else {
            throw DestinationRuntimesError.notValidVersionFormat(String(last))
        }

        return semanticVersion
    }
}

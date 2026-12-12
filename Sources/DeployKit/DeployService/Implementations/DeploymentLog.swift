import Foundation
import LoggingKitWrapper

/// One instance per deployment. Never share the active operation or credentials across runs.
final class DeploymentLog {
    let logger: any LoggerWrapper
    let component: String
    private var operation = "preparation"
    private var secrets: [String] = []

    init(logger: any LoggerWrapper, component: String) {
        self.logger = logger
        self.component = component
    }

    func start(_ operation: String) {
        self.operation = operation
        logger.debug(for: Self.self, message: "[\(component)] Starting \(operation)")
    }

    func finish() {
        logger.debug(for: Self.self, message: "[\(component)] Finished \(operation)")
    }

    func info(_ message: String) {
        logger.info(for: Self.self, message: "[\(component)] \(message)")
    }

    func protect(_ values: String...) {
        secrets.append(contentsOf: values)
    }

    func failure(_ error: any Error) {
        let detail = DeploymentDiagnostic.message(error, secrets: secrets)
        logger.error(for: Self.self, message: "[\(component)] Failed \(operation) — \(detail)")
    }
}

import ExecutorCore
import LoggingKitWrapper

protocol DeploymentWorkflow: DeployService {
    var logger: (any LoggerWrapper)? { get }
    var component: String { get }
    var credentials: (any AppleAPITokenOperation)? { get }
    func performDeployment(options: DeployServiceParameters, log: DeploymentLog?) async throws
}

extension DeploymentWorkflow {
    func deploy(options: DeployServiceParameters) async throws {
        let log = logger.map { DeploymentLog(logger: $0, component: component) }
        log?
            .info(
                "Starting \(options.scheme) \(options.tag) (\(options.buildNumber)) for \(options.platform.rawValue)"
            )
        do {
            try await performDeployment(options: options, log: log)
        } catch {
            log?.failure(error)
            // Preserve the deployment error even when removal fails too.
            do {
                try cleanCredentials(log)
            } catch {
                log?.failure(error)
            }
            throw error
        }
        do {
            try cleanCredentials(log)
        } catch {
            log?.failure(error)
            throw error
        }
        log?.info("Completed \(options.scheme) \(options.tag) (\(options.buildNumber))")
    }

    private func cleanCredentials(_ log: DeploymentLog?) throws {
        guard let credentials else { return }

        log?.start("temporary Apple credential cleanup")
        try credentials.unloadFastlaneAPIToken()
        log?.finish()
    }

    func loadCredentials(_ operation: any AppleAPITokenOperation, log: DeploymentLog?) throws -> XcodeAuth {
        log?.start("App Store Connect credential resolution")
        let token = try operation.loadFastlaneAPIToken()
        let key = token.key.privateKeyContent()
        log?.protect(token.key, key, token.keyID, token.issuerID)
        log?.finish()
        return XcodeAuth(
            issuerID: token.issuerID,
            privateKeyID: token.keyID,
            privateKey: key,
            appleAPITokenDirectory: operation.directory
        )
    }
}

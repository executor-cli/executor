import ExecutorCore
import LoggingKitWrapper
import XcodeBuild

struct DeployServiceDefault: XcodeDeployment {
    let component = "deploy"
    let validator: (any AppValidator)?
    let deployOperation: any AppTransporter
    let appleAPITokenOperation: any AppleAPITokenOperation
    let archiveServices: any XcodeBuildServices
    let exportArchiveServices: any XcodeBuildServices
    let version: any AgvToolOperation
    var sentryOperation: (any SentryOperation)?
    var logger: (any LoggerWrapper)?
    let verbose: Bool

    func performDeployment(options: DeployServiceParameters, log: DeploymentLog?) async throws {
        try await archiveAndExport(options, log: log)
        let auth = try loadCredentials(appleAPITokenOperation, log: log)
        let file = try exportedFile(options, recursive: false, log: log)
        if let validator {
            log?.start("App Store validation of \(file)")
            try await validator.validate(file: file, auth: auth, options: options)
            log?.finish()
        }
        log?.start("App Store upload of \(file)")
        try await deployOperation.upload(file: file, auth: auth, options: options)
        log?.finish()
        log?.info("App Store upload completed for \(file.basename)")
        try await publishToSentry(options, log: log)
    }
}

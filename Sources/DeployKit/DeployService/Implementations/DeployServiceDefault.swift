import ExecutorCore
import LoggingKitWrapper
import XcodeBuild

struct DeployServiceDefault: XcodeDeployment {
    let component = "deploy"
    let deployOperation: any ITuneTransporter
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
        try await validate(file, options: options, auth: auth, log: log)
        try await upload(file, options: options, auth: auth, log: log)
        try await publishToSentry(options, log: log)
    }

    private func validate(
        _ file: AbsolutePath, options: DeployServiceParameters, auth: XcodeAuth, log: DeploymentLog?
    ) async throws {
        log?.start("App Store validation of \(file)")
        try await deployOperation.altoolValidateApp(
            file: file,
            platform: options.platform,
            auth: auth,
            buildNumber: options.buildNumber,
            marketingVersion: options.tag
        )
        log?.finish()
    }

    private func upload(
        _ file: AbsolutePath, options: DeployServiceParameters, auth: XcodeAuth, log: DeploymentLog?
    ) async throws {
        log?.start("App Store upload of \(file)")
        try await deployOperation.altoolUploadApp(file: file, platform: options.platform, auth: auth)
        log?.finish()
        log?.info("App Store upload completed for \(file.basename)")
    }
}

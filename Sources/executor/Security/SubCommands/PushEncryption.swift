import ArgumentParser
import Foundation
import Path
import SecurityKit

struct PushEncryptionParameters: ParsableArguments {
    @Option(
        help: "The AWS S3 endpoint.",
        transform: URL.init(
            string:
        )
    )
    var endpoint: URL?

    @Option(
        help: "The AWS S3 Access Key ID."
    )
    var accessKeyID: String?

    @Option(
        help: "The AWS S3 Secret Key."
    )
    var secretKey: String?

    @Option(
        help: "The AWS S3 Bucket Name. The root folder. default: \"ios-certificates-fastlane\""
    )
    var bucket: String = "ios-certificates-profiles"

    @Option(
        help: "The AWS Client S3 timeout.",
        transform: TimeInterval.init
    )
    var clientTimeout: TimeInterval?

    @Option(
        help: "The AWS S3 region. default: \"us-west-2\""
    )
    var region: String = "us-west-2"

    @Option(
        help: "The team ID name"
    )
    var teamID: String?

    @Option(
        help: "The type of certificate. Can be: appstore, adhoc, enterprise or development default: \"appstore\""
    )
    var type: MatchCertType = .appstore

    @Flag(
        help: """
        See some additional information
        """
    )
    var verbose: Bool = false
}

struct PushEncryption: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "push",
        abstract: "Install provisioning profiles and certificates.",
        discussion: ""
    )

    @Argument(
        help: "The filename to install",
        transform: { try AbsolutePath(validating: $0, relativeTo: .currentWorkingDirectory) }
    )
    var filename: AbsolutePath

    @Option(
        help: """
        The archive path
        """,
        completion: .directory,
        transform: { try AbsolutePath(validating: $0, relativeTo: .currentWorkingDirectory) }
    )
    var directory: AbsolutePath = .currentWorkingDirectory

    @OptionGroup
    var options: PushEncryptionParameters

    func run() async throws {
        let parameters = SecurityKitFactory.makeMatchParameters(
            host: options.endpoint,
            accessKeyID: options.accessKeyID,
            secretKey: options.secretKey,
            bucket: options.bucket,
            timeout: options.clientTimeout,
            region: options.region
        )
        let awsStorage = try SecurityKitFactory.makeRemoteFilesStorage(
            parameters: parameters,
            verbose: options.verbose
        )

        try await SecurityKitFactory.push(
            path: filename,
            currentDirectory: directory,
            remoteFilesStorage: awsStorage
        )
    }
}

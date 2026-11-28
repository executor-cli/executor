import DestinationDevices
import ExecutorCore
import Foundation

extension AbsolutePath {
    static let archivePath = AbsolutePath.temporary.appending(component: "archive")
}

public enum DeployServiceError: Error, Equatable, Sendable {
    case notFoundExportOptionsPlist
    case notFoundUploadFile(for: Platform)
    case invalidNotarization(id: String, message: String, status: String)
}

public protocol DeployService: Sendable {
    func deploy(
        options: DeployServiceParameters
    ) async throws
}

public struct DeployServiceParameters: Sendable {
    public let buildNumber: String
    public let tag: String
    public let scheme: String
    public let platform: Platform
    public let archivePath: AbsolutePath
    public let exportArchivePath: AbsolutePath
    public let exportOptionsPlist: AbsolutePath?
    public let sentryProjectId: String?
    public let enableClining: Bool
}

public enum DeployCLIType: String, Sendable {
    case pkg
    case zip
}

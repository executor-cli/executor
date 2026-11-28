import Foundation

public struct MatchParameters: Sendable {
    let host: URL?
    let accessKeyID: String?
    let secretKey: String?
    let bucket: String?
    let timeout: TimeInterval?
    let region: String?
    let needMiddleware: Bool = false
}

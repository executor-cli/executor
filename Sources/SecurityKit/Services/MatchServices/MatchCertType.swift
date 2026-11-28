import Foundation

public enum MatchCertType: String, CaseIterable, Sendable {
    case appstore = "AppStore"
    case notary = "Notary"
    case development = "Development"
}

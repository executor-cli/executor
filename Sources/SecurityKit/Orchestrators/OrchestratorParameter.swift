import Foundation

public struct OrchestratorParameter: Sendable {
    public let teamID: String?
    public let type: MatchCertType

    public init(teamID: String?, type: MatchCertType) {
        self.teamID = teamID
        self.type = type
    }
}

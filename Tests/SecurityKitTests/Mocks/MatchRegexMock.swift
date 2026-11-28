import Foundation
@testable import SecurityKit

final class MatchRegexMock: MatchRegex, @unchecked Sendable {
    var profilesReturnValue = ""
    var profilesReceivedInvocations: [(
        type: MatchCertType,
        appName: String,
        teamID: String?,
        formats: Set<ProvisioningProfileFormat>
    )] = []

    func profiles(
        type: MatchCertType,
        appName: String,
        teamID: String?,
        formats: Set<ProvisioningProfileFormat>
    ) -> String {
        profilesReceivedInvocations.append((type, appName, teamID, formats))
        return profilesReturnValue
    }

    var certsReturnValue = ""
    var certsReceivedInvocations: [(
        type: MatchCertType,
        platforms: Set<MatchPlatform>,
        teamID: String?,
        formats: Set<CertificateFormat>
    )] = []

    func certs(
        type: MatchCertType,
        platforms: Set<MatchPlatform>,
        teamID: String?,
        formats: Set<CertificateFormat>
    ) -> String {
        certsReceivedInvocations.append((type, platforms, teamID, formats))
        return certsReturnValue
    }
}

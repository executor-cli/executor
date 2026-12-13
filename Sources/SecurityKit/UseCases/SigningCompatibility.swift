import Foundation

/// Shared checks for staged assets and the identities available after import.
enum SigningCompatibility {
    static func check(
        profiles: [ProvisioningProfile],
        signingCertificates: Set<Data>,
        bundleIdentifier: String,
        teamIdentifier: String?,
        type: MatchCertType,
        now: Date = Date()
    ) throws {
        guard !profiles.isEmpty else { throw SecurityError.missingProvisioningProfiles }
        guard !signingCertificates.isEmpty else {
            throw SecurityError.noValidSigningIdentity
        }

        try checkMetadata(
            profiles: profiles,
            bundleIdentifier: bundleIdentifier,
            teamIdentifier: teamIdentifier,
            type: type,
            now: now
        )
        for profile in profiles {
            guard profile.developerCertificates.contains(where: signingCertificates.contains) else {
                throw SecurityError.provisioningProfileCertificateMismatch(
                    name: profile.name,
                    path: profile.path.pathString
                )
            }
        }
    }

    /// Match installs the app and its extensions together. An extension profile
    /// still cannot sign the host app, so keep this rule local to installation.
    private static func isExtension(_ identifier: String, of bundleIdentifier: String) -> Bool {
        let prefix = bundleIdentifier + "."
        guard !bundleIdentifier.isEmpty, identifier.hasPrefix(prefix) else { return false }

        let suffix = identifier.dropFirst(prefix.count)
        return suffix.split(separator: ".", omittingEmptySubsequences: false).allSatisfy { component in
            !component.isEmpty && component.allSatisfy {
                $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "-")
            }
        }
    }

    static func checkMetadata(
        profiles: [ProvisioningProfile],
        bundleIdentifier: String,
        teamIdentifier: String?,
        type: MatchCertType,
        now: Date = Date()
    ) throws {
        let expectedTeam = teamIdentifier ?? profiles.first?.teamIdentifier
        for profile in profiles {
            guard let expiration = profile.expirationDate else {
                throw SecurityError.invalidProfile(name: profile.name, reason: "Missing expiration date.")
            }
            guard expiration > now else {
                throw SecurityError.expiredProvisioningProfile(
                    name: profile.name,
                    path: profile.path.pathString
                )
            }
            guard profile.matches(bundleID: bundleIdentifier) ||
                isExtension(profile.bundleIdentifier, of: bundleIdentifier) else {
                throw SecurityError.invalidProfile(
                    name: profile.name,
                    reason: "Expected bundle \(bundleIdentifier)."
                )
            }

            if let expectedTeam, profile.teamIdentifier != expectedTeam {
                throw SecurityError.invalidProfile(
                    name: profile.name,
                    reason: "Expected team \(expectedTeam)."
                )
            }
            if type == .appstore, profile.teamIdentifier?.isEmpty != false {
                throw SecurityError.invalidProfile(name: profile.name, reason: "Missing team identifier.")
            }
            if type == .appstore, profile.path.extension?.lowercased() == "mobileprovision",
               !profile.allowsAppStoreDistribution {
                throw SecurityError.invalidProfile(
                    name: profile.name,
                    reason: "Expected App Store distribution."
                )
            }
        }
    }
}

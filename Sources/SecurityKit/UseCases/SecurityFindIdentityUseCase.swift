import Foundation

public protocol SecurityFindIdentityUseCase: Sendable {
    func getDeveloperIDApplication() async throws -> String
    func getDeveloperIDInstaller() async throws -> String
}

struct SecurityFindIdentityUseCaseDefault: SecurityFindIdentityUseCase {
    private let securityIdentitiesUseCase: any SecurityIdentitiesUseCase
    private let securityServices: any SecurityServices
    private let verbose: Bool

    init(
        securityIdentitiesUseCase: any SecurityIdentitiesUseCase,
        securityServices: any SecurityServices,
        verbose: Bool
    ) {
        self.securityIdentitiesUseCase = securityIdentitiesUseCase
        self.securityServices = securityServices
        self.verbose = verbose
    }

    func getDeveloperIDInstaller() async throws -> String {
        // Use the broader `matching` set so callers can resolve identities even when the
        // chain is not currently trusted (e.g. CI runners without WWDR intermediates).
        let securities = try await securityServices.findIdentity(verbose: verbose)
        let names = try securityIdentitiesUseCase.parseIdentities(from: securities)
            .matching
            .map(\.name)
        guard let developerIDInstaller = names
            .first(where: { $0.contains("Developer ID Installer:") }) else {
            if verbose {
                print("Not found Developer ID Installer")
            }
            throw SecurityFindIdentityError.notFoundDeveloperIDApplication
        }

        return developerIDInstaller
    }

    func getDeveloperIDApplication() async throws -> String {
        let securities = try await securityServices.findIdentity(verbose: verbose)
        let names = try securityIdentitiesUseCase.parseIdentities(from: securities)
            .matching
            .map(\.name)
        guard let developerIDApplication = names
            .first(where: { $0.contains("Developer ID Application:") })
        else {
            if verbose {
                print("Not found Developer ID Application")
            }
            throw SecurityFindIdentityError.notFoundDeveloperIDInstaller
        }

        return developerIDApplication
    }
}

enum SecurityFindIdentityError: Error {
    case notFoundDeveloperIDApplication
    case notFoundDeveloperIDInstaller
}

import Foundation

protocol SecurityIdentitiesUseCase: Sendable {
    func parseIdentities(from output: String) throws -> IdentityListing
}

struct SecurityIdentitiesUseCaseDefault: SecurityIdentitiesUseCase {
    func parseIdentities(from output: String) throws -> IdentityListing {
        var matching: [Identity] = []
        var valid: [Identity] = []
        // Outputs missing both headers (older macOS, or `-v` runs that only print one block)
        // are routed to `matching` so consumers default to the broader, on-disk truth.
        var section: Section = .matching

        for line in output.components(separatedBy: .newlines) {
            if line.contains("Matching identities") {
                section = .matching
                continue
            }
            if line.contains("Valid identities only") {
                section = .valid
                continue
            }

            guard let identity = Self.parse(line: line) else { continue }

            switch section {
            case .matching: matching.append(identity)
            case .valid: valid.append(identity)
            }
        }

        return IdentityListing(matching: matching, valid: valid)
    }

    private enum Section { case matching, valid }

    private static func parse(line: String) -> Identity? {
        guard let indexEnd = line.firstIndex(of: ")"),
              let index = Int(line[line.startIndex ..< indexEnd].trimmingCharacters(in: .whitespaces)),
              let hashRange = line.range(of: #"[0-9A-Z]{40,}"#, options: .regularExpression),
              let nameRange = line.range(of: #""(.+)""#, options: .regularExpression)
        else { return nil }

        let hash = String(line[hashRange])
        let name = String(line[nameRange]).trimmingCharacters(in: CharacterSet(charactersIn: "\""))
        return Identity(index: index, hash: hash, name: name)
    }
}

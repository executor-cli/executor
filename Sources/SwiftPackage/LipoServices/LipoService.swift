import CommandLineKit

public protocol LipoService: Sendable {
    @discardableResult
    func lipo(
        parameters: [String],
        verbose: Bool
    ) async throws -> String
}

struct LipoServiceDefault: LipoService {
    @discardableResult
    func lipo(
        parameters: [String],
        verbose: Bool = false
    ) async throws -> String {
        try await CommandRunner.output(of: .init("/usr/bin/lipo", arguments: parameters), verbose: verbose)
    }
}

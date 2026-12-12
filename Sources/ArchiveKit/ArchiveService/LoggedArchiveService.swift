import ExecutorCore
import LoggingKitWrapper

/// Keep archive paths, arguments, tool output and errors out of diagnostics.
struct LoggedArchiveService: ArchiveService {
    let service: any ArchiveService
    let logger: (any LoggerWrapper)?
    let verbose: Bool

    var extensionName: String {
        service.extensionName
    }

    func archive(_ source: AbsolutePath, into destination: AbsolutePath, named: String) async throws {
        if verbose {
            logger?.debug(for: Self.self, message: "[archive] Starting compression")
        }
        do {
            try await service.archive(source, into: destination, named: named)
        } catch {
            logger?.error(for: Self.self, message: "[archive] Failed compression")
            throw error
        }
        if verbose {
            logger?.debug(for: Self.self, message: "[archive] Finished compression")
        }
    }

    func unarchive(_ source: AbsolutePath, named: String) throws {
        if verbose {
            logger?.debug(for: Self.self, message: "[archive] Starting extraction")
        }
        do {
            try service.unarchive(source, named: named)
        } catch {
            logger?.error(for: Self.self, message: "[archive] Failed extraction")
            throw error
        }
        if verbose {
            logger?.debug(for: Self.self, message: "[archive] Finished extraction")
        }
    }
}

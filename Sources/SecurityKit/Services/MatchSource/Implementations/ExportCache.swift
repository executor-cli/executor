#if os(macOS)
import AppleDeveloperAPI
import Foundation

actor ExportCache {
    struct Key: Hashable, Sendable {
        let appName: String
        let kinds: [String]
        let directory: String
    }

    private var tasks: [Key: Task<ArtifactExportSummary, Error>] = [:]

    func summary(
        for key: Key,
        fetch: @Sendable @escaping () async throws -> ArtifactExportSummary
    ) async throws -> ArtifactExportSummary {
        if let existing = tasks[key] {
            return try await existing.value
        }
        let task = Task { try await fetch() }
        tasks[key] = task
        do {
            return try await task.value
        } catch {
            tasks[key] = nil
            throw error
        }
    }
}
#endif

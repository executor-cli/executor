import Foundation
import Path

/// Output of a dry-run audit on a ``MatchSource``: surfaces the regex pattern applied
/// (if any), the candidate keys/paths that passed and failed the filter, and the
/// downloaded local files for inspection.
public struct DryRunReport: Sendable, Equatable {
    public enum Kind: String, Sendable {
        case certificates
        case profiles
    }

    /// Whether the report is about certificates or profiles.
    public let kind: Kind

    /// The regex pattern applied to candidate paths. `nil` indicates no client-side regex
    /// (e.g. `apple-developer-api` filters server-side via bundle id + distribution kind).
    public let pattern: String?

    /// Candidate paths/keys that passed the filter and would be installed.
    public let matched: [String]

    /// Candidate paths/keys that did NOT pass the filter and were skipped.
    /// Always empty when ``pattern`` is `nil`.
    public let unmatched: [String]

    /// Local files actually written to disk during the audit, in the same order as ``matched``.
    public let localFiles: [AbsolutePath]

    public init(
        kind: Kind,
        pattern: String?,
        matched: [String],
        unmatched: [String],
        localFiles: [AbsolutePath]
    ) {
        self.kind = kind
        self.pattern = pattern
        self.matched = matched
        self.unmatched = unmatched
        self.localFiles = localFiles
    }
}
